// Starts `primer language-server` for the .primer files that are open, and stops it when VS Code closes.
// Everything that the editor shows about a program, apart from the colours, comes from that server: the
// problems, where a name is declared, hover, completion and formatting. See docs/reference.md, "In an editor".
const vscode = require("vscode");
const { LanguageClient } = require("vscode-languageclient/node");

let client;

function start() {
    const command = vscode.workspace.getConfiguration("primer").get("path") || "primer";
    client = new LanguageClient(
        "primer",
        "Primer",
        { command, args: ["language-server"] },
        { documentSelector: [{ scheme: "file", language: "primer" }, { scheme: "untitled", language: "primer" }] }
    );
    return client.start().catch((error) => {
        client = undefined;
        vscode.window
            .showErrorMessage(
                `Could not start \`${command} language-server\`: ${error.message}. Install Primer and put it in the PATH, or set "primer.path" to the primer command.`,
                "Open settings"
            )
            .then((choice) => {
                if (choice) vscode.commands.executeCommand("workbench.action.openSettings", "primer.path");
            });
    });
}

async function stop() {
    if (client) {
        const running = client;
        client = undefined;
        await running.stop();
    }
}

function activate(context) {
    context.subscriptions.push(
        vscode.commands.registerCommand("primer.restart", async () => {
            await stop();
            await start();
        }),
        vscode.workspace.onDidChangeConfiguration(async (change) => {
            if (change.affectsConfiguration("primer.path")) {
                await stop();
                await start();
            }
        })
    );
    return start();
}

function deactivate() {
    return stop();
}

module.exports = { activate, deactivate };
