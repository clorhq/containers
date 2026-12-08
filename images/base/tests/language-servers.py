import json
import os
import subprocess
import tempfile
from http.client import parse_headers
from pathlib import Path


def initialize(command, workspace):
    print(f"Initializing {' '.join(command)}", flush=True)
    params = {
        "processId": os.getpid(),
        "rootUri": workspace.as_uri(),
        "workspaceFolders": [{"uri": workspace.as_uri(), "name": "project"}],
        "capabilities": {},
    }
    request = json.dumps(
        {"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": params}
    ).encode()
    with subprocess.Popen(
        command, cwd=workspace, stdin=subprocess.PIPE, stdout=subprocess.PIPE
    ) as server:
        try:
            server.stdin.write(f"Content-Length: {len(request)}\r\n\r\n".encode() + request)
            server.stdin.flush()
            while True:
                length = parse_headers(server.stdout).get("Content-Length")
                if length is None:
                    raise RuntimeError(f"{command[0]} closed its LSP stream")
                response = json.loads(server.stdout.read(int(length)))
                if response.get("id") == 1 and "method" not in response:
                    if not response.get("result", {}).get("capabilities"):
                        raise RuntimeError(f"{command[0]} failed to initialize: {response}")
                    break
        finally:
            server.kill()


with tempfile.TemporaryDirectory() as directory:
    workspace = Path(directory) / "app"
    subprocess.run(["cargo", "new", "--quiet", "--vcs", "none", workspace], check=True)
    subprocess.run(["cargo", "run", "--quiet", "--offline"], cwd=workspace, check=True)
    for command in [
        ["tsc", "--lsp", "--stdio"],
        ["gopls", "serve"],
        ["rust-analyzer"],
        ["phpactor", "language-server"],
    ]:
        initialize(command, workspace)

    # Use the installed gems, like a project with its editor dependencies locked.
    (workspace / "Gemfile").write_text('source "https://rubygems.org"\ngem "ruby-lsp"\ngem "debug"\n')
    subprocess.run(["bundle", "lock", "--local"], cwd=workspace, check=True)
    initialize(["ruby-lsp"], workspace)
