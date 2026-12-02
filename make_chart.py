from pathlib import Path
import matplotlib.pyplot as plt

groups = [
    "Ahead of Schedule\n(< 0 days)\nn = 88,163",
    "On Time\n(0 days)\nn = 1,280",
    "Delayed\n(> 0 days)\nn = 6,381",
]
avg_scores = [4.29, 4.04, 2.27]
low_score_pct = [9.19, 12.27, 62.36]

fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(12, 5))

ax1.bar(groups, avg_scores, color=["#2E7D32", "#5C6BC0", "#C62828"])
ax1.set_title("Average Review Score (1-5)")
ax1.set_ylim(0, 5.2)
ax1.grid(axis="y", linestyle="--", alpha=0.4)

ax2.bar(groups, low_score_pct, color=["#2E7D32", "#5C6BC0", "#C62828"])
ax2.set_title("Share of Low Reviews (<= 2, %)")
ax2.set_ylim(0, 75)
ax2.grid(axis="y", linestyle="--", alpha=0.4)

bars1 = ax1.bar(groups, avg_scores, color=["#2E7D32", "#5C6BC0", "#C62828"])
ax1.set_title("Average Review Score (1-5)")
ax1.set_ylim(0, 5.2)
ax1.grid(axis="y", linestyle="--", alpha=0.4)

for bar in bars1:
    h = bar.get_height()
    ax1.text(
        bar.get_x() + bar.get_width() / 2,
        h + 0.12,
        f"{h:.2f}",
        ha="center",
        va="bottom",
        fontsize=10,
        fontweight="bold",
    )

bars2 = ax2.bar(groups, low_score_pct, color=["#2E7D32", "#5C6BC0", "#C62828"])
ax2.set_title("Share of Low Reviews (<= 2, %)")
ax2.set_ylim(0, 75)
ax2.grid(axis="y", linestyle="--", alpha=0.4)

for bar in bars2:
    h = bar.get_height()
    ax2.text(
        bar.get_x() + bar.get_width() / 2,
        h + 1.5,
        f"{h:.2f}%",
        ha="center",
        va="bottom",
        fontsize=10,
        fontweight="bold",
    )

fig.suptitle("Olist Delivery Timing vs. Customer Review Scores", fontsize=14, fontweight="bold")
fig.tight_layout()

output_path = Path("visuals/delivery_reviews_summary.png")
output_path.parent.mkdir(parents=True, exist_ok=True)
plt.savefig(output_path, dpi=300)
plt.close()

print(f"Saved chart to {output_path.resolve()}")