"use strict";

const assert = require("node:assert/strict");
const { execFileSync, spawn } = require("node:child_process");
const { once } = require("node:events");
const { mkdtempSync, readFileSync, rmSync } = require("node:fs");
const { tmpdir } = require("node:os");
const { join } = require("node:path");
const { createInterface } = require("node:readline");
const { pathToFileURL } = require("node:url");

// Launch the MCP command Claude resolves from the installed plugin.
async function screenshotWithMCP(fixtureURL, screenshotPath) {
    const installedPlugins = JSON.parse(
        execFileSync("claude", ["plugin", "list", "--json"]),
    );
    const plugin = installedPlugins.find(
        ({ id }) => id === "chrome-devtools-mcp@claude-plugins-official",
    );
    assert.equal(
        plugin?.enabled,
        true,
        "Chrome DevTools MCP must be enabled in Claude",
    );
    const { command, args, env } = plugin.mcpServers["chrome-devtools"];
    assert.ok(
        args.includes("--headless"),
        "Chrome DevTools MCP must launch headlessly",
    );
    assert.ok(
        args.includes("--executablePath=/usr/local/bin/chromium"),
        "MCP must use bundled Chromium",
    );

    const server = spawn(command, args, {
        env: { ...process.env, ...env },
        stdio: ["pipe", "pipe", "inherit"],
    });
    const lines = createInterface({ input: server.stdout });
    const messages = lines[Symbol.asyncIterator]();
    let requestID = 0;

    // Send one request at a time, skipping any unsolicited MCP notifications.
    async function request(method, params) {
        const id = ++requestID;
        server.stdin.write(
            `${JSON.stringify({ jsonrpc: "2.0", id, method, params })}\n`,
        );
        for (;;) {
            const line = await messages.next();
            assert.ok(!line.done, `MCP disconnected during ${method}`);
            const reply = JSON.parse(line.value);
            if (reply.id === id) {
                assert.ok(
                    !reply.error,
                    `${method}: ${JSON.stringify(reply.error)}`,
                );
                return reply.result;
            }
        }
    }

    // A tool can report an error even when its JSON-RPC request succeeds.
    async function callTool(name, args) {
        const reply = await request("tools/call", { name, arguments: args });
        assert.ok(!reply.isError, `${name}: ${JSON.stringify(reply.content)}`);
        return reply.content;
    }

    try {
        await once(server, "spawn");
        await request("initialize", {
            protocolVersion: "2025-11-25",
            capabilities: {},
            clientInfo: { name: "clor-browser-smoke", version: "1" },
        });
        server.stdin.write(
            '{"jsonrpc":"2.0","method":"notifications/initialized"}\n',
        );

        const pages = await callTool("new_page", {
            url: fixtureURL,
            timeout: 10_000,
        });
        const pageID = pages[0].text.match(/^(\d+): .* \[selected\]/m)?.[1];
        assert.ok(
            pageID,
            `new_page did not select the fixture: ${JSON.stringify(pages)}`,
        );
        await callTool("wait_for", {
            pageId: Number(pageID),
            text: ["Report loaded"],
            timeout: 10_000,
        });
        await callTool("take_screenshot", {
            pageId: Number(pageID),
            filePath: screenshotPath,
        });
    } finally {
        server.stdin.end();
        lines.close();
    }
}

// Both paths wait for the same page content and write a PNG to a fresh directory.
async function main() {
    const browserTool = process.argv[2];
    assert.ok(
        ["mcp", "playwright"].includes(browserTool),
        "pass mcp or playwright",
    );
    const directory = mkdtempSync(join(tmpdir(), "clor-browser-"));
    const screenshotPath = join(directory, "report.png");
    const fixtureURL = pathToFileURL(join(__dirname, "browser.html")).href;
    const pngSignature = Buffer.from("89504e470d0a1a0a", "hex");

    try {
        if (browserTool === "mcp") {
            await screenshotWithMCP(fixtureURL, screenshotPath);
        } else {
            execFileSync(
                "playwright",
                [
                    "screenshot",
                    "--timeout",
                    "10000",
                    "--wait-for-selector",
                    "#report-ready",
                    fixtureURL,
                    screenshotPath,
                ],
                { stdio: "inherit" },
            );
        }
        const png = readFileSync(screenshotPath);
        assert.ok(
            png.length > pngSignature.length,
            `${browserTool} screenshot is empty`,
        );
        assert.deepEqual(
            png.subarray(0, pngSignature.length),
            pngSignature,
            "expected a PNG screenshot",
        );
        console.log(`${browserTool} screenshot passed (${png.length} bytes)`);
    } finally {
        rmSync(directory, { recursive: true, force: true });
    }
}

main().catch((error) => {
    console.error(error);
    process.exitCode = 1;
});
