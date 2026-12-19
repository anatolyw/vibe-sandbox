#!/usr/bin/env node

/**
 * OpenCode notification forwarding script.
 *
 * Forwards notification events from OpenCode running
 * inside Docker to the Hammerspoon HTTP server on macOS.
 *
 * Requires Node.js 22+.
 * No external dependencies.
 */

const {
    OPENCODE_NOTIFIER_URL,
    OPENCODE_NOTIFIER_TOKEN,
} = process.env;

const [
    event = "unknown",
    message = "",
    projectName = "",
    sessionId = "",
] = process.argv.slice(2);

async function main() {
    if (!OPENCODE_NOTIFIER_URL || !OPENCODE_NOTIFIER_TOKEN) {
        throw new Error(
            "OpenCode notifier environment variables are missing."
        );
    }

    if (!message.trim()) {
        throw new Error("Notification message is empty.");
    }

    const url = new URL(
        "/notify",
        OPENCODE_NOTIFIER_URL
    );

    const response = await fetch(url, {
        method: "POST",

        headers: {
            "Authorization":
                `Bearer ${OPENCODE_NOTIFIER_TOKEN}`,
            "Content-Type": "application/json",
        },

        body: JSON.stringify({
            event,
            message,
            projectName,
            sessionId,
        }),

        signal: AbortSignal.timeout(5000),
    });

    if (!response.ok) {
        throw new Error(
            `Notification failed: HTTP ${response.status}`
        );
    }

    console.log(
        `[OpenCode Notifier] ${event}: notification delivered`
    );
}

main().catch((error) => {
    console.error(
        `[OpenCode Notifier] ${error.message}`
    );

    process.exitCode = 1;
});
