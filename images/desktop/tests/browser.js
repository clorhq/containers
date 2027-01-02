"use strict";

const assert = require("node:assert/strict");
const fs = require("node:fs");
const { execFileSync } = require("node:child_process");
const { chromium, expect } = require("/home/user/.npm-global/lib/node_modules/@playwright/test");

function xsettings() {
    return execFileSync("dump_xsettings", { encoding: "utf8" });
}

function windows() {
    return execFileSync("xwininfo", ["-root", "-tree"], { encoding: "utf8" });
}

async function verify(browser) {
    const page = await browser.newPage({
        viewport: { width: 960, height: 640 },
        deviceScaleFactor: 2,
    });
    page.setDefaultTimeout(10000);
    const errors = [];
    const clicks = [];
    const qualities = [];
    page.on("pageerror", error => errors.push(error.message));
    page.on("websocket", socket => socket.on("framesent", ({ payload }) => {
        if (payload[0] === 5 && payload[1] === 1) {
            clicks.push([payload.readUInt16BE(2), payload.readUInt16BE(4)]);
        }
        if (payload[0] === 2) {
            // RFB SetEncodings advertises JPEG quality as -32 through -23.
            let quality = null;
            for (let i = 4; i < payload.length; i += 4) {
                const value = payload.readInt32BE(i);
                if (value >= -32 && value <= -23) quality = value + 32;
            }
            qualities.push(quality);
        }
    }));

    const url = "http://127.0.0.1:6080/";
    const invalid = await page.request.post(url + "__clor_dpi", {
        headers: { "X-Clor-Scale": "201" },
    });
    assert.equal(invalid.status(), 400);
    const response = await page.goto(url);
    assert.equal(response.headers()["cache-control"], "no-cache");
    async function checkDisplay(width, height, scale, dpi) {
        await page.waitForFunction(([w, h]) => {
            const canvas = document.querySelector("#noVNC_container canvas");
            return canvas?.width === w && canvas.height === h &&
                Math.abs(canvas.getBoundingClientRect().width - innerWidth) < 1;
        }, [width, height]);
        await expect.poll(() => execFileSync("xrandr", ["--current"], { encoding: "utf8" }))
            .toContain(`current ${width} x ${height},`);
        await expect.poll(xsettings).toContain(`Gdk/WindowScalingFactor ${scale}\n`);
        await expect.poll(xsettings).toContain(`Xft/DPI ${dpi * 1024}\n`);
        const ratio = Math.round(100 * width / page.viewportSize().width) / 100;
        const px = n => Math.round(n * ratio);
        await expect.poll(windows).toContain(`${width}x${px(40)}+0+0`);
        const padding = 2 * px(10) + px(12);
        const cell = Math.min(px(62), Math.floor((width - px(24) - padding) / 11));
        const dockWidth = 11 * cell + padding;
        const dockHeight = cell + px(16);
        const left = Math.floor((width - dockWidth) / 2);
        const top = height - dockHeight - px(24);
        await expect.poll(windows).toContain(`${dockWidth}x${dockHeight}+${left}+${top}`);
    }
    await checkDisplay(1920, 1280, 2, 96);
    // Exercise the non-focusable first-launch notification at 2x without downloading an app.
    const phase = value => execFileSync("xprop", ["-root", "-f", "CLOR_INSTALL_kdenlive",
        "8u", "-set", "CLOR_INSTALL_kdenlive", value]);
    const notification = () => {
        const id = windows().match(/(0x[\da-f]+) "Awesome drawin".*656x184\+632\+868/);
        return id && execFileSync("xwininfo", ["-id", id[1]], { encoding: "utf8" })
            .includes("Map State: IsViewable");
    };
    phase("download");
    await expect.poll(notification).toBeTruthy();
    phase("done");
    await expect.poll(notification).toBeFalsy();
    await page.locator("#noVNC_container canvas").click({ position: { x: 850, y: 550 } });
    await expect.poll(() => clicks.at(-1)).toEqual([1700, 1100]);

    const control = name => page.locator("#noVNC_setting_" + name);
    assert.equal(await control("encoding").inputValue(), "auto");
    assert.equal(await control("quality").inputValue(), "8");
    await control("view_clip").evaluate(input => input.click());
    await page.setViewportSize({ width: 900, height: 600 });
    await checkDisplay(1800, 1200, 2, 96);

    async function select(name, value) {
        await control(name).evaluate((input, selected) => {
            input.value = selected;
            input.dispatchEvent(new Event("change"));
        }, value);
    }
    await select("resize", "off");
    await checkDisplay(1800, 1200, 2, 96);
    await select("resize", "scale");
    await checkDisplay(1800, 1200, 2, 96);
    await select("resize", "remote");
    await page.setViewportSize({ width: 1920, height: 1080 });
    await checkDisplay(3069, 1726, 1, 154);
    await page.setViewportSize({ width: 900, height: 600 });
    await checkDisplay(1800, 1200, 2, 96);

    // Change monitor density without changing the CSS viewport.
    const session = await page.context().newCDPSession(page);
    await session.send("Emulation.setDeviceMetricsOverride", {
        width: 900, height: 600, deviceScaleFactor: 1.5, mobile: false,
    });
    await checkDisplay(1350, 900, 1, 144);
    await control("hidpi").evaluate(input => input.click());
    await checkDisplay(900, 600, 1, 96);
    await page.setViewportSize({ width: 480, height: 560 });
    await checkDisplay(480, 560, 1, 96);
    await page.setViewportSize({ width: 900, height: 600 });
    await checkDisplay(900, 600, 1, 96);

    // Exercise the same signal as a large, poorly compressed Tight rectangle.
    await page.evaluate(async () => {
        const { default: UI } = await import("./app/ui.js");
        UI.rfb._trackImage(65536, 64000, false);
    });
    await expect.poll(() => qualities.at(-1)).toBe(8);
    await expect.poll(() => qualities.at(-1)).toBe(null);

    await select("encoding", "jpeg");
    await expect.poll(() => qualities.at(-1)).toBe(8);
    await select("encoding", "lossless");
    await expect.poll(() => qualities.at(-1)).toBe(null);
    assert.equal(await control("quality").isDisabled(), true);
    // A failed settings update must leave a usable 1x desktop.
    await page.route("**/__clor_dpi", route => route.fulfill({ status: 503 }));
    await control("hidpi").evaluate(input => input.click());
    await page.setViewportSize({ width: 840, height: 560 });
    await checkDisplay(840, 560, 1, 96);
    // Click through the viewer, including minimize and restore on the panel.
    const canvas = page.locator("#noVNC_container canvas");
    const click = (x, y) => canvas.click({ position: { x, y } });
    await click(228, 497); // Ghostty is the third of eleven dock icons.
    await expect.poll(windows, { timeout: 180000 }).toContain('"ghostty" "com.mitchellh.ghostty"');
    const active = () => execFileSync("xprop", ["-root", "_NET_ACTIVE_WINDOW"], { encoding: "utf8" });
    await expect.poll(active).toMatch(/0x[1-9a-f]/);
    // A hidden GTK window can appear before the terminal accepts input.
    const dir = fs.mkdtempSync("/tmp/desktop-terminal-");
    try {
        await expect.poll(async () => {
            await page.keyboard.type(`tput colors > ${dir}/colors`, { delay: 10 });
            await page.keyboard.press("Enter");
            await page.waitForTimeout(150);
            return fs.existsSync(`${dir}/colors`) && fs.readFileSync(`${dir}/colors`, "utf8").trim();
        }, { timeout: 10000 }).toBe("256");
    } finally {
        fs.rmSync(dir, { recursive: true, force: true });
    }
    const terminal = active();
    await click(330, 20);
    await expect.poll(active).not.toEqual(terminal);
    await click(330, 20);
    await expect.poll(active).toEqual(terminal);
    await page.keyboard.press("Alt+F4");
    await expect.poll(windows).not.toContain('"ghostty" "com.mitchellh.ghostty"');
    assert.deepEqual(errors, []);
}

(async () => {
    const browser = await chromium.launch();
    try {
        await verify(browser);
    } finally {
        await browser.close();
    }
})().catch(error => {
    console.error(error);
    process.exitCode = 1;
});
