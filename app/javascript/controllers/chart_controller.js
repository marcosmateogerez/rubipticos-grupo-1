import { Controller } from "@hotwired/stimulus"
import { Chart, registerables } from "chart.js"

Chart.register(...registerables)

export default class extends Controller {
    static values = {
        type: { type: String, default: "bar" },
        data: Object,
        options: { type: Object, default: {} }
    }

    connect() {
        Chart.defaults.font.family = "'Plus Jakarta Sans', system-ui, -apple-system, sans-serif"
        this.renderChart()

        this.themeObserver = new MutationObserver(() => {
            this.renderChart()
        })
        this.themeObserver.observe(document.documentElement, {
            attributes: true,
            attributeFilter: ["data-bs-theme"]
        })
    }

    disconnect() {
        if (this.themeObserver) this.themeObserver.disconnect()
        if (this.chart) this.chart.destroy()
    }

    renderChart() {
        if (this.chart) this.chart.destroy()

        const ctx = this.element.getContext("2d")
        const themedData = this.applyRubyPalette(this.dataValue)
        const mergedOptions = this.buildOptions()

        this.chart = new Chart(ctx, {
            type: this.typeValue,
            data: themedData,
            options: mergedOptions
        })
    }

    applyRubyPalette(rawData) {
        const isDark = document.documentElement.getAttribute("data-bs-theme") === "dark"
        const rubyPrimary = isDark ? "#fb7185" : "#9f1239"
        const rubyFill = isDark ? "rgba(251, 113, 133, 0.22)" : "rgba(159, 18, 57, 0.14)"
        const rubyBar = isDark ? "rgba(251, 113, 133, 0.85)" : "rgba(159, 18, 57, 0.85)"
        const slateBar = isDark ? "rgba(148, 163, 184, 0.45)" : "rgba(100, 116, 139, 0.35)"
        const emeraldBar = isDark ? "rgba(52, 211, 153, 0.82)" : "rgba(16, 185, 129, 0.82)"

        const cloned = JSON.parse(JSON.stringify(rawData))
        if (!cloned.datasets) return cloned

        cloned.datasets = cloned.datasets.map((ds) => {
            if (ds.themeRole === "ruby") {
                ds.backgroundColor = this.typeValue === "line" ? rubyFill : rubyBar
                ds.borderColor = rubyPrimary
            } else if (ds.themeRole === "emerald") {
                ds.backgroundColor = this.typeValue === "line" ? "rgba(16, 185, 129, 0.15)" : emeraldBar
                ds.borderColor = isDark ? "#34d399" : "#10b981"
            } else if (ds.themeRole === "slate") {
                ds.backgroundColor = slateBar
                ds.borderColor = isDark ? "#94a3b8" : "#64748b"
            }
            return ds
        })

        return cloned
    }

    buildOptions() {
        const isDark = document.documentElement.getAttribute("data-bs-theme") === "dark"
        const textColor = isDark ? "#94a3b8" : "#64748b"
        const gridColor = isDark ? "rgba(148, 163, 184, 0.10)" : "rgba(15, 23, 42, 0.06)"
        const isCircular = ["doughnut", "pie"].includes(this.typeValue)

        const baseOptions = {
            responsive: true,
            maintainAspectRatio: false,
            plugins: {
                legend: {
                    position: "bottom",
                    labels: {
                        color: textColor,
                        usePointStyle: true,
                        pointStyle: "circle",
                        padding: 18,
                        font: { size: 12, weight: "500" }
                    }
                },
                tooltip: {
                    backgroundColor: isDark ? "#1e293b" : "#0f172a",
                    titleColor: "#f8fafc",
                    bodyColor: "#e2e8f0",
                    padding: 10,
                    cornerRadius: 8
                }
            }
        }

        if (!isCircular) {
            baseOptions.scales = {
                x: {
                    ticks: { color: textColor, font: { size: 11 } },
                    grid: { display: false },
                    border: { color: gridColor }
                },
                y: {
                    beginAtZero: true,
                    ticks: { color: textColor, precision: 0, font: { size: 11 } },
                    grid: { color: gridColor },
                    border: { display: false }
                }
            }
        }

        return this.deepMerge(baseOptions, this.optionsValue)
    }

    deepMerge(target, source) {
        const output = Object.assign({}, target)
        for (const key of Object.keys(source)) {
            if (source[key] instanceof Object && key in target && !Array.isArray(source[key])) {
                output[key] = this.deepMerge(target[key], source[key])
            } else {
                output[key] = source[key]
            }
        }
        return output
    }
}