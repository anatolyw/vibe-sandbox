# Web Search with SearXNG

## Add SearXNG to docker-compose.yml

- See [docker-compose.yml](../docker-compose.yml)
- Run: `docker compose up -d --force-recreate searxng`
- Check status: `docker compose ps`
- Check logs: `docker compose logs -f searxng`

## Verify accessibility from your vibe container

```bash
docker compose exec vibe node -e '
fetch("http://searxng:8080/")
  .then(async r => {
    console.log("HTTP:", r.status);
    console.log("Accessible:", r.ok);
  })
  .catch(console.error);
'
```
Expected output:
```text
HTTP: 200
Accessible: true
```

## Enable SearXNG's JSON search interface

SearXNG will create after first start `.vibe-home/searxng/settings.yml`

Add inside:
```yaml
use_default_settings: true

search:
  formats:
    - html
    - json
``` 

## Replace default secret key

- Generate a random key on your host: `openssl rand -hex 32`
- Add the generated value to your project-root `.env`: `SEARXNG_SECRET=your-generated-random-value`

Verify inside container

```bash
docker compose exec searxng printenv SEARXNG_SECRET
```

## Test JSON search from the vibe container

Run:
```bash
docker compose exec vibe node -e '
(async () => {
  const url = "http://searxng:8080/search?q=OpenAI+Responses+API&format=json";
  const response = await fetch(url);

  console.log("HTTP:", response.status);

  if (!response.ok) {
    console.error(await response.text());
    process.exitCode = 1;
    return;
  }

  const data = await response.json();

  console.log("Query:", data.query);
  console.log("Results:", data.results.length);

  for (const result of data.results.slice(0, 5)) {
    console.log("\nTitle:", result.title);
    console.log("URL:", result.url);
  }
})().catch(console.error);
'
```
Output example:
```
HTTP: 200
Query: OpenAI Responses API
Results: 30

Title: Responses Overview | OpenAI API Reference
URL: https://developers.openai.com/api/reference/responses/overview

Title: Responses | OpenAI API Reference
URL: https://developers.openai.com/api/reference/python/resources/responses

Title: Use the Azure OpenAI Responses API - Microsoft Foundry
URL: https://learn.microsoft.com/en-us/azure/foundry/openai/how-to/responses

Title: Build on the OpenAI API Platform
URL: https://platform.openai.com/api-reference/responses

Title: Responses | OpenAI API Reference
URL: https://developers.openai.com/api/reference/python/resources/responses/
```

## Verify MCP

```bash
docker compose exec vibe sh -lc '
  node --version
  npm list -g mcp-searxng
  command -v mcp-searxng
'
```

## SKILL

See [skills/web-research/SKILL.md](../.vibe-home/opencode/config/skills/web-research/SKILL.md)

## Test actual Internet search/fetch with OpenCode

Prompt:
```text
Research the OpenAI Responses API tool calling documentation.

You MUST:
1. Use searxng_web_search for Internet search.
2. Use Playwright only to open URLs returned by SearXNG.
3. Never navigate Playwright to Google, Bing, DuckDuckGo,
   or another search engine.
4. Report which MCP tools you used.
```