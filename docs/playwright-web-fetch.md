# Web Fetch with Playwright

## Verify in container

```bash
playwright-mcp --help
```

## MCP Server config

```json
"playwright": {
  "type": "local",
  "command": [
    "playwright-mcp",
    "--headless",
    "--browser",
    "chromium",
    "--no-sandbox"
  ],
  "timeout": 120000,
  "disabled": false
}
```

Inside OpenCode, exec: `/mcps`
