// Remote resizing, clipping and input must use the same physical pixel grid.
// Fit a 2x laptop, but limit the extra work on larger and denser screens.
export default class DesktopScale {
    constructor(resize) {
        this.ratio = 1;
        this.resize = resize;
    }

    disconnect() {
        clearInterval(this.monitor);
        this.resize = null;
    }

    // Serialize requests, then recheck the latest viewport. Never enlarge the
    // framebuffer if the desktop couldn't scale the applications to match.
    ready(width, height, enabled) {
        // Chromium can miss resolution media query events when a resize
        // coincides with a monitor change. Only compare DPR, never read layout.
        if (!this.monitor) {
            this.monitor = setInterval(() => {
                if (this.dpr !== devicePixelRatio) {
                    this.dpr = devicePixelRatio;
                    this.resize?.();
                }
            }, 500);
        }
        this.dpr = devicePixelRatio;
        if (this.pending) return false;
        const ratio = enabled ? Math.max(1, Math.min(devicePixelRatio, 2,
            4096 / width, 2560 / height, Math.sqrt(5300000 / (width * height)))) : 1;
        const percent = Math.round(100 * ratio);
        if (percent === this.percent) {
            this.ratio = ratio;
            return true;
        }
        if (this.failed === percent && performance.now() < this.retryAfter) return true;

        this.pending = true;
        fetch("./__clor_dpi", {
            method: "POST",
            headers: { "X-Clor-Scale": String(percent) },
            signal: AbortSignal.timeout(5000),
        }).then(response => {
            if (response.status !== 204) throw Error(response.statusText);
            this.percent = percent;
            this.failed = null;
        }).catch(error => {
            console.warn("Could not change desktop scale", error);
            this.failed = percent;
            this.retryAfter = performance.now() + 5000;
        }).finally(() => {
            this.pending = false;
            this.resize?.();
        });
        return false;
    }
}
