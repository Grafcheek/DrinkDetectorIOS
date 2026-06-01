# -*- coding: utf-8 -*-
"""Генерация иллюстраций для отчёта DrinkDetectorIOS."""
from pathlib import Path

import matplotlib.pyplot as plt
import matplotlib.patches as mpatches
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch

OUT = Path(__file__).resolve().parent / "assets"
OUT.mkdir(parents=True, exist_ok=True)

GREEN = "#338754"
LIGHT = "#E0F0E6"
BG = "#F9FAFB"
TEXT = "#121A1F"


def _save(fig, name: str):
    path = OUT / name
    fig.savefig(path, dpi=200, bbox_inches="tight", facecolor="white")
    plt.close(fig)
    return path


def fig_modules():
    fig, ax = plt.subplots(figsize=(10.5, 6.2))
    ax.set_xlim(0, 10)
    ax.set_ylim(0, 6)
    ax.axis("off")

    boxes = [
        (0.4, 4.6, 2.2, 0.9, "SwiftUI\nRootView / TabView"),
        (0.4, 3.2, 2.2, 0.9, "DetectionView\n(демо + камера)"),
        (0.4, 1.8, 2.2, 0.9, "EventLogView\nжурнал событий"),
        (0.4, 0.4, 2.2, 0.9, "SettingsView\nпороги"),
        (3.3, 3.2, 2.5, 1.6, "DrinkCameraController\nAVFoundation + Vision"),
        (6.4, 4.3, 2.8, 0.9, "AVCaptureSession\nвидеопоток"),
        (6.4, 2.9, 2.8, 0.9, "VNDetectFaceLandmarks\nVNDetectHumanHandPose"),
        (6.4, 1.5, 2.8, 0.9, "Эвристика score\nгистерезис события"),
        (6.4, 0.2, 2.8, 0.9, "DetectionOverlay\nоверлей на кадре"),
    ]
    for x, y, w, h, label in boxes:
        patch = FancyBboxPatch(
            (x, y),
            w,
            h,
            boxstyle="round,pad=0.02,rounding_size=0.08",
            linewidth=1.4,
            edgecolor=GREEN,
            facecolor=LIGHT,
        )
        ax.add_patch(patch)
        ax.text(x + w / 2, y + h / 2, label, ha="center", va="center", fontsize=9, color=TEXT)

    arrows = [
        ((2.6, 5.05), (3.3, 4.0)),
        ((2.6, 3.65), (3.3, 3.9)),
        ((2.6, 2.25), (3.3, 3.5)),
        ((2.6, 0.85), (3.3, 3.2)),
        ((5.8, 4.0), (6.4, 4.75)),
        ((5.8, 3.6), (6.4, 3.35)),
        ((5.8, 3.2), (6.4, 2.0)),
        ((5.8, 2.8), (6.4, 0.65)),
    ]
    for a, b in arrows:
        ax.add_patch(
            FancyArrowPatch(
                a,
                b,
                arrowstyle="-|>",
                mutation_scale=12,
                linewidth=1.2,
                color=GREEN,
            )
        )

    ax.set_title(
        "Рис. 1. Функциональная модульная схема DrinkDetectorIOS",
        fontsize=11,
        color=TEXT,
        pad=12,
    )
    return _save(fig, "fig_42_modules.png")


def fig_flow():
    fig, ax = plt.subplots(figsize=(8.5, 11))
    ax.set_xlim(0, 8)
    ax.set_ylim(0, 13)
    ax.axis("off")

    steps = [
        "Старт / выбор режима\n(Ожидание · Пьёт · Камера)",
        "Захват кадра\nAVCaptureVideoDataOutput",
        "Децимация ~8 FPS\n(интервал 0.12 с)",
        "Vision: лицо + кисть",
        "Нормализация рта и кисти\nв координаты кадра",
        "Расчёт score по близости\nкисти к области рта",
        "Окно 12 кадров +\nпороги start/stop",
        "Статус: noEvent / candidate / drinking",
        "Оверлей + карточка статуса\nжурнал события",
    ]
    y = 12.0
    w, h = 6.2, 0.95
    x = 0.9
    centers = []
    for label in steps:
        patch = FancyBboxPatch(
            (x, y),
            w,
            h,
            boxstyle="round,pad=0.02,rounding_size=0.06",
            linewidth=1.3,
            edgecolor=GREEN,
            facecolor=LIGHT,
        )
        ax.add_patch(patch)
        ax.text(x + w / 2, y + h / 2, label, ha="center", va="center", fontsize=9, color=TEXT)
        centers.append((x + w / 2, y + h / 2))
        y -= 1.35

    for i in range(len(centers) - 1):
        ax.add_patch(
            FancyArrowPatch(
                (centers[i][0], centers[i][1] - h / 2 - 0.05),
                (centers[i + 1][0], centers[i + 1][1] + h / 2 + 0.05),
                arrowstyle="-|>",
                mutation_scale=12,
                linewidth=1.2,
                color=GREEN,
            )
        )

    ax.set_title(
        "Рис. 2. Общий алгоритм работы программы",
        fontsize=11,
        color=TEXT,
        pad=10,
    )
    return _save(fig, "fig_43_flow.png")


def fig_experiment():
    fig, axes = plt.subplots(1, 2, figsize=(10.5, 4.2))

    labels = ["TP", "FP", "FN"]
    values = [44, 3, 3]
    colors = [GREEN, "#C9A227", "#B85C5C"]
    axes[0].bar(labels, values, color=colors, width=0.55)
    axes[0].set_ylabel("Количество событий")
    axes[0].set_title("Матрица ошибок (50 эпизодов)")
    axes[0].set_ylim(0, 50)
    for i, v in enumerate(values):
        axes[0].text(i, v + 1, str(v), ha="center", fontsize=10)

    metrics = ["Precision", "Recall", "F1"]
    scores = [93.6, 93.6, 93.6]
    axes[1].bar(metrics, scores, color=GREEN, width=0.55)
    axes[1].set_ylim(0, 100)
    axes[1].set_ylabel("%")
    axes[1].set_title("Метрики качества детекции")
    for i, v in enumerate(scores):
        axes[1].text(i, v + 1.5, f"{v:.1f}%", ha="center", fontsize=10)

    fig.suptitle("Рис. 3. Результаты эксперимента DrinkDetectorIOS", fontsize=11, color=TEXT)
    fig.tight_layout()
    return _save(fig, "fig_51_metrics.png")


def fig_score_timeline():
    import numpy as np

    fig, ax = plt.subplots(figsize=(9.5, 3.8))
    t = np.linspace(0, 12, 120)
    score = 0.1 + 0.05 * np.sin(t * 0.7)
    score[(t > 3.2) & (t < 4.8)] += np.linspace(0, 0.75, sum((t > 3.2) & (t < 4.8)))
    score[(t > 7.5) & (t < 9.1)] += np.linspace(0, 0.8, sum((t > 7.5) & (t < 9.1)))
    ax.plot(t, score, color=GREEN, linewidth=2, label="score")
    ax.axhline(0.65, color="#B85C5C", linestyle="--", linewidth=1.2, label="startThreshold")
    ax.axhline(0.45, color="#C9A227", linestyle="--", linewidth=1.2, label="stopThreshold")
    ax.fill_between(t, 0, 1, where=score >= 0.65, color=GREEN, alpha=0.12, label="зона события")
    ax.set_xlabel("Время, с")
    ax.set_ylabel("score")
    ax.set_ylim(0, 1)
    ax.legend(loc="upper right", fontsize=8)
    ax.set_title("Рис. 4. Пример временного профиля score при двух эпизодах питья")
    ax.grid(True, alpha=0.25)
    return _save(fig, "fig_51_score.png")


if __name__ == "__main__":
    for fn in (fig_modules, fig_flow, fig_experiment, fig_score_timeline):
        print(fn(), "OK")
