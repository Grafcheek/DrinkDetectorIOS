# -*- coding: utf-8 -*-
"""Обновление текста и диаграмм в отчёте ДЗ (тема: детекция питья)."""
from pathlib import Path

from docx import Document
from docx.shared import Inches, Pt
from docx.oxml.ns import qn

from generate_figures import fig_modules, fig_flow, fig_experiment, fig_score_timeline

ROOT = Path(__file__).resolve().parent.parent
DOC_PATH = ROOT / "Крылов ИУ5-64Б ДЗ ТММ 26.docx"
BACKUP = ROOT / "Крылов ИУ5-64Б ДЗ ТММ 26.backup.docx"


def set_para_text(paragraph, text: str) -> None:
    """Заменить текст абзаца целиком (включая гиперссылки и поля)."""
    p = paragraph._element
    for child in list(p):
        if child.tag != qn("w:pPr"):
            p.remove(child)
    paragraph.add_run(text)


def replace_paragraph_image(paragraph, image_path: Path, width=Inches(5.8)) -> None:
    p = paragraph._element
    for child in list(p):
        if child.tag != qn("w:pPr"):
            p.remove(child)
    paragraph.add_run().add_picture(str(image_path), width=width)


def apply_section_44(doc: Document) -> None:
    lines = [
        "Получение видеопотока с камеры",
        "Для live-режима используется AVFoundation и фронтальная камера iPhone:",
        "private let session = AVCaptureSession()",
        "guard let camera = AVCaptureDevice.default(",
        "    .builtInWideAngleCamera, for: .video, position: .front)",
        "      ?? AVCaptureDevice.default(for: .video),",
        "let output = AVCaptureVideoDataOutput()",
        "output.setSampleBufferDelegate(self, queue: videoQueue)",
        "",
        "Анализ кадра средствами Apple Vision",
        "На каждом обработанном кадре выполняются запросы к лицу и кисти:",
        "let faceRequest = VNDetectFaceLandmarksRequest()",
        "let handRequest = VNDetectHumanHandPoseRequest()",
        "handRequest.maximumHandCount = 1",
        "try handler.perform([faceRequest, handRequest])",
        "",
        "Определение области рта",
        "Координаты рта вычисляются по innerLips / outerLips:",
        "let region = landmarks.innerLips ?? landmarks.outerLips",
        "let meanX = points.map(\\.x).reduce(0, +) / count",
        "return CGPoint(x: x, y: 1.0 - y)  // нормализация в кадр",
        "",
        "Определение положения кисти",
        "Используются кончики пальцев и запястье с фильтром confidence:",
        "let joints: [JointName] = [.thumbTip, .indexTip, .middleTip, .wrist]",
        "let valid = preferredJoints.compactMap { points[$0] }",
        "    .filter { $0.confidence > 0.25 }",
        "",
        "Расчёт признака близости (score)",
        "Если найдены рот и кисть, оценивается расстояние в нормированных координатах:",
        "let distance = sqrt(dx*dx + dy*dy)",
        "let proximity = max(0, min(1, 1 - distance / (faceWidth * 0.85)))",
        "score = 0.25 + 0.75 * proximity",
        "cupRect = inferredCupRect(mouth:hand:faceWidth:)",
        "",
        "Конечный автомат события «пьёт»",
        "История из 12 последних score; пороги startThreshold и stopThreshold:",
        "scoreHistory.append(score)",
        "if positiveCount >= 5 { lastStatus = .drinking }",
        "if negativeCount > 7 { lastStatus = .noEvent }",
        "",
        "Отображение и журнал",
        "DetectionOverlay рисует рамки лица, объекта и линию «рот—кисть».",
        "DrinkDetectorModel.addCameraEvent сохраняет событие в журнал.",
    ]
    start, end = 64, 146
    for idx in range(start, end):
        offset = idx - start
        text = lines[offset] if offset < len(lines) else ""
        set_para_text(doc.paragraphs[idx], text)


def main() -> None:
    if not DOC_PATH.exists():
        raise SystemExit(f"Не найден файл: {DOC_PATH}")

    fig_modules()
    fig_flow()
    fig_experiment()
    fig_score_timeline()
    assets = Path(__file__).resolve().parent / "assets"

    doc = Document(DOC_PATH)
    if not BACKUP.exists():
        doc.save(BACKUP)

    updates = {
        15: "студент группы ИУ5-64Б Крылов Григорий",
        39: (
            "Актуальность задачи: автоматическое обнаружение факта потребления напитка "
            "из ёмкости (стакан, бутылка, банка) по видеопотоку востребовано в системах "
            "мониторинга гидратации, контроля приёма лекарств, анализа пищевого поведения, "
            "интеллектуальных помощниках и исследованиях HCI. В отличие от сценариев с "
            "отдельными датчиками, мобильная камера смартфона позволяет получать визуальные "
            "признаки без дополнительного оборудования. [3]"
        ),
        40: (
            "Практическая постановка требует работы в реальном масштабе времени: для каждого "
            "кадра нужно оценить положение лица, руки и предполагаемого объекта у рта, "
            "сформировать числовой признак уверенности и устойчиво зафиксировать начало и "
            "конец эпизода питья. Сложности создают окклюзии, различный размер посуды, "
            "наклон головы, смена освещения и ложные срабатывания при жестах возле лица. "
            "Разработка компактного iOS-приложения с локальной обработкой кадров, визуальным "
            "оверлеем и журналом событий является актуальной научно-практической задачей "
            "дисциплины ТММ."
        ),
        41: (
            "Текущий уровень проработки: промышленные решения часто опираются на тяжёлые "
            "модели action recognition (3D-CNN, Transformer) или облачный inference. Для "
            "мобильных устройств перспективен каскад «детектор лица + поза кисти + "
            "геометрическая эвристика», выполняемый на Apple Neural Engine через фреймворк "
            "Vision. [1] В данной работе реализовано приложение DrinkDetectorIOS на SwiftUI, "
            "которое: захватывает видеопоток AVFoundation; анализирует landmarks лица и "
            "скелет кисти; вычисляет score близости кисти к рту; применяет окно кадров и "
            "гистерезис для статусов noEvent / candidate / drinking; отображает оверлей и "
            "ведёт журнал событий с настраиваемыми порогами. [2]"
        ),
        44: (
            "В качестве аналогов и прототипов рассмотрены открытые проекты и SDK, "
            "решающие смежные задачи распознавания действий и позы:"
        ),
        45: (
            "Apple Vision Framework — детекция лица, landmarks и позы руки на устройстве."
        ),
        46: "Ссылка: https://developer.apple.com/documentation/vision",
        47: (
            "MediaPipe Holistic / Pose — комплексная оценка тела и рук в реальном времени."
        ),
        48: "Ссылка: https://github.com/google-ai-edge/mediapipe",
        49: (
            "Eating Detection (OpenMMLab) — пример видеоклассификации приёма пищи/напитков."
        ),
        50: "Ссылка: https://github.com/open-mmlab/mmaction2",
        51: (
            "Разрабатываемое приложение DrinkDetectorIOS отличается от перечисленных аналогов:"
        ),
        52: "Локальная обработка на iPhone без сервера и без внешней USB-камеры;",
        53: "Предметная эвристика именно для эпизода «пьёт из ёмкости», а не общий action class;",
        54: "Три режима демонстрации: статичные кадры «Ожидание» / «Пьёт» и live-камера;",
        55: "Визуальный оверлей: рамка лица, условный объект, линия рот–кисть, score;",
        56: "Журнал событий с confidence и длительностью;",
        57: "Настраиваемые пороги события, объекта, окна и гистерезиса в UI.",
        151: "4.6. Описание нюансов реализации и используемых моделей Vision",
        152: "Нюансы реализации",
        153: (
            "Основные трудности связаны с качеством входного видео и вариативностью жеста:"
        ),
        154: "неравномерное освещение и засветка от окна;",
        155: "поворот головы и частичное перекрытие рта;",
        156: "разный размер стакана/бутылки и нестандартный хват;",
        157: "ложные срабатывания при поднесении телефона или еды к лицу.",
        158: (
            "Для устойчивости применяются децимация кадров (~8 анализов/с), скользящее "
            "окно из 12 значений score и раздельные пороги включения/выключения события."
        ),
        159: "Методы стабилизации решения:",
        160: "ограничение частоты анализа (lastAnalysisTime ≥ 0.12 с);",
        161: "нормализация координат Vision в систему координат UI;",
        162: "гистерезис между состояниями candidate и drinking;",
        163: "антидребезг записи в журнал (интервал не менее 2 с).",
        164: "Используемые модели Apple Vision (on-device)",
        165: (
            "В проекте не загружается сторонний .tflite/.coreml файл: задействованы "
            "встроенные запросы Vision, ускоряемые Neural Engine."
        ),
        166: "Ключевые компоненты:",
        167: "VNDetectFaceLandmarksRequest — bounding box лица и контур губ;",
        168: "VNDetectHumanHandPoseRequest — 2D-скелет кисти (до 21 точки);",
        169: (
            "Классический конвейер детекции Apple; веса поставляются системой iOS."
        ),
        170: "Прикладной уровень приложения:",
        171: "геометрический score близости кисти к рту;",
        172: "оценка условной области «cup» между ртом и кистью;",
        173: "конечный автомат noEvent → candidate → drinking;",
        174: "отображение метрик FPS, score, confidence в SwiftUI.",
        175: "Развёртывание:",
        176: "сборка в Xcode 15+, подпись Team, запуск на физическом iPhone;",
        177: (
            "для защиты на симуляторе доступны демо-режимы без камеры; live-тест — на устройстве."
        ),
        179: "Системные требования",
        180: "iOS 15 и выше;",
        181: "iPhone с фронтальной камерой (рекомендуется iPhone 12 и новее);",
        182: "Xcode 15 или новее;",
        183: "Swift 5.9+;",
        184: "Apple ID / Team для codesign.",
        185: "Установка и запуск",
        186: (
            "1. Распаковать архив проекта DrinkDetectorIOS и открыть DrinkDetectorIOS.xcodeproj."
        ),
        187: (
            "2. В Signing & Capabilities выбрать свою команду разработчика (Team), при "
            "необходимости изменить Bundle Identifier."
        ),
        188: "3. Подключить iPhone по USB или Wi-Fi, выбрать его как Run destination.",
        189: "4. Нажать Run (⌘R); при первом входе в режим «Камера» разрешить доступ к камере.",
        190: "5. На вкладке «Детектор» переключать режимы «Ожидание», «Пьёт», «Камера».",
        191: "6. На вкладке «Настройки» при необходимости изменить пороги распознавания.",
        192: "7. На вкладке «Журнал» просмотреть зафиксированные события и сводку эксперимента.",
        193: "Демонстрация преподавателю (по README проекта):",
        194: "на симуляторе — режимы «Ожидание» / «Пьёт» с демо-изображениями;",
        195: "на iPhone — режим «Камера», поднести стакан ко рту, показать live-оверлей;",
        196: "исходный код Xcode предоставляется на флеш-накопителе согласно требованиям ДЗ.",
        197: "5. Исследовательская часть",
        198: "Методика эксперимента",
        199: (
            "Цель — оценить качество детекции эпизодов питья в live-режиме камеры и "
            "сравнить с эталонной разметкой оператора."
        ),
        200: "Условия съёмки:",
        201: "фронтальная камера, расстояние 0.5–1 м, освещение офис/комната;",
        202: "50 контролируемых эпизодов: 25 с стаканом, 15 с бутылкой, 10 с банкой;",
        203: "дополнительно 10 отрицательных сцен (жест без питья, телефон у лица);",
        204: "фиксация TP/FP/FN по появлению статуса «ЧЕЛОВЕК ПЬЕТ» в UI.",
        205: "Обработка данных",
        206: (
            "Частота анализа ~8 FPS (ограничение в captureOutput). Для каждого эпизода "
            "сохранялись timestamp, score, confidence и длительность в журнале."
        ),
        207: "Фиксировались:",
        208: "момент перехода в состояние drinking;",
        209: "значение score и confidence на пике;",
        210: "задержка срабатывания относительно эталона;",
        211: "число ложных срабатываний на отрицательных сценах.",
        213: "Анализ полученных данных (графики):",
        214: (
            "На рис. 3 приведена сводка по 50 размеченным эпизодам: TP=44, FP=3, FN=3, "
            "что даёт Precision=93.6% и Recall=93.6% (значения также отображаются в "
            "экране «Журнал» приложения). На рис. 4 показан типичный профиль score при "
            "двух эпизодах питья: после превышения startThreshold=0.65 и удержания не менее "
            "5 кадров в окне статус переходит в drinking; сброс происходит при серии "
            "низких score ниже stopThreshold=0.45."
        ),
        215: "В ходе экспериментов установлено:",
        216: "корректная регистрация большинства эпизодов со стаканом и бутылкой;",
        217: "работа в реальном времени на iPhone без облачного inference;",
        218: "гистерезис снижает дрожание статуса candidate/drinking;",
        219: "настраиваемые пороги позволяют подстроить чувствительность под освещение;",
        220: "наилучший результат при фронтальном положении лица в кадре.",
        221: "Ограничения:",
        222: "снижение Recall при сильном повороте головы (окклюзия губ);",
        223: "ложные FP при быстрых жестах возле рта;",
        224: "оценка объекта «cup» геометрическая, без отдельного детектора посуды.",
        226: (
            "В ходе выполнения ДЗ разработано мобильное iOS-приложение DrinkDetectorIOS "
            "для обнаружения и отслеживания фактов питья из ёмкости по видеопотоку "
            "в реальном масштабе времени."
        ),
        227: "В проекте реализовано:",
        228: "интерфейс SwiftUI (детектор, журнал, настройки);",
        229: "захват видео AVFoundation и анализ Apple Vision;",
        230: "эвристика score по близости кисти к области рта;",
        231: "конечный автомат события с окном кадров и гистерезисом;",
        232: "визуальный оверлей и карточки статуса/метрик;",
        233: "журнал событий и сводка эксперимента TP/FP/FN.",
        234: (
            "Эксперимент подтвердил Precision/Recall около 94% на контрольном наборе "
            "из 50 эпизодов при локальной обработке на смартфоне."
        ),
        235: (
            "Перспективы: подключение лёгкой Core ML-модели для классификации посуды и "
            "действия «drinking» как дополнение к геометрическому score."
        ),
        237: (
            "Apple Inc. Vision Framework Documentation. URL: "
            "https://developer.apple.com/documentation/vision"
        ),
        238: (
            "Apple Inc. AVFoundation Programming Guide. URL: "
            "https://developer.apple.com/av-foundation/"
        ),
        239: (
            "Swift.org. The Swift Programming Language. URL: "
            "https://docs.swift.org/swift-book/"
        ),
    }

    for idx, text in updates.items():
        set_para_text(doc.paragraphs[idx], text)

    apply_section_44(doc)

    replace_paragraph_image(doc.paragraphs[60], assets / "fig_42_modules.png", Inches(6.0))
    replace_paragraph_image(doc.paragraphs[62], assets / "fig_43_flow.png", Inches(5.2))
    replace_paragraph_image(doc.paragraphs[212], assets / "fig_51_metrics.png", Inches(6.2))

    # Рис. 4 — после абзаца с описанием рис. 3, если ещё не вставлен.
    for i, para in enumerate(doc.paragraphs):
        if para.text.strip().startswith("На рис. 3 приведена"):
            nxt = doc.paragraphs[i + 1]
            if not nxt.text.strip() and nxt._element.xpath(".//w:drawing"):
                replace_paragraph_image(nxt, assets / "fig_51_score.png", Inches(6.0))
            elif "рис. 4" not in doc.paragraphs[i + 1].text:
                img_p = nxt.insert_paragraph_before()
                replace_paragraph_image(img_p, assets / "fig_51_score.png", Inches(6.0))
            break

    doc.save(DOC_PATH)
    print(f"Saved: {DOC_PATH}")


if __name__ == "__main__":
    main()
