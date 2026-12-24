// Serves build/web on http://localhost:8765 so the web version can be tried in a browser.
import { createServer } from "node:http";
import { readFile, writeFile } from "node:fs/promises";
import { extname, join, normalize } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(fileURLToPath(new URL(".", import.meta.url)), "..", "build", "web");
const types = {
  ".html": "text/html", ".js": "text/javascript", ".wasm": "application/wasm",
  ".pck": "application/octet-stream", ".png": "image/png",
};

createServer(async (req, res) => {
  // POST /__shot?name=x with a PNG data URL saves a picture of the game in screenshots/.
  if (req.method === "POST" && req.url.startsWith("/__shot")) {
    const name = (new URL(req.url, "http://x").searchParams.get("name") ?? "shot").replace(/[^a-z0-9-]/gi, "");
    let data = "";
    for await (const chunk of req) data += chunk;
    await writeFile(join(root, "..", "..", "screenshots", `${name}.png`), Buffer.from(data.split(",")[1], "base64"));
    return res.writeHead(200).end("ok");
  }
  const path = decodeURIComponent(new URL(req.url, "http://x").pathname);
  const file = normalize(join(root, path === "/" ? "index.html" : path));
  if (!file.startsWith(root)) return res.writeHead(403).end();
  try {
    const body = await readFile(file);
    res.writeHead(200, { "Content-Type": types[extname(file)] ?? "application/octet-stream", "Cache-Control": "no-store" });
    res.end(body);
  } catch {
    res.writeHead(404).end();
  }
}).listen(8765, () => console.log("La Cantine web: http://localhost:8765"));
