import { spawn, spawnSync } from "node:child_process";
import { createWriteStream, existsSync } from "node:fs";
import { mkdir, mkdtemp, readFile, writeFile } from "node:fs/promises";
import { delimiter, dirname, join, relative, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { parseArgs } from "node:util";

const { values: options } = parseArgs({ options: {
  "web-only": { type: "boolean" },
  "native-build": { type: "string" },
  "installer": { type: "string" },
  "upgrade-fixture": { type: "string" },
  "output": { type: "string" },
} });
if (Boolean(options.installer) !== Boolean(options["upgrade-fixture"]) || (options.installer && options["web-only"])) {
  throw new Error("Use both --installer and --upgrade-fixture on a disposable Windows machine, outside --web-only.");
}
const web = fileURLToPath(new URL("../", import.meta.url));
const root = resolve(web, "..");
const output = resolve(root, options.output ?? "build/acceptance");
await mkdir(output, { recursive: true });
const reportDir = await mkdtemp(join(output, "run-"));
const jsonPath = join(reportDir, "report.json");
const browserReport = join(reportDir, "playwright.json");
const browserArtifacts = join(reportDir, "browser");
const windows = process.platform === "win32";
const git = (...args) => spawnSync("git", args, { cwd: root, encoding: "utf8", windowsHide: true }).stdout?.trim();
const started = new Date().toISOString();
const report = { schemaVersion: 1, started, source: { head: git("rev-parse", "HEAD"), dirty: Boolean(git("status", "--porcelain")) },
  environment: { platform: process.platform, arch: process.arch, node: process.version }, results: [] };
const env = { ...process.env, CI: "true", WRANGLER_SEND_METRICS: "false",
  WRANGLER_LOG_PATH: join(reportDir, "wrangler"),
  RIM_BROWSER_REPORT: browserReport, RIM_BROWSER_ARTIFACTS: browserArtifacts };
delete env.RIM_ACCEPTANCE_NATIVE;

const rel = path => relative(reportDir, path).replaceAll("\\", "/");
let active;
let cancelled = false;
function terminate(child) {
  if (!child?.pid || child.exitCode !== null || child.signalCode !== null) return;
  if (windows) spawnSync("taskkill.exe", ["/PID", String(child.pid), "/T", "/F"], { windowsHide: true, timeout: 10_000 });
  else {
    try { process.kill(-child.pid, "SIGKILL"); } catch (error) { if (error.code !== "ESRCH") throw error; }
  }
}
for (const signal of ["SIGINT", "SIGTERM"]) process.on(signal, () => { cancelled = true; terminate(active); });

function record(id, title, status, detail, artifacts = []) {
  report.results.push({ id, title, status, detail, artifacts });
  console.log(status.toUpperCase() + " " + title + (detail ? " — " + detail : ""));
}

async function stage(id, title, executable, args, {
  cwd = web, variables = env, timeout = 180_000, artifacts = [], visibleWindow = false,
} = {}) {
  if (cancelled) { record(id, title, "unverified", "Run interrupted"); return false; }
  const log = join(reportDir, id + ".log");
  console.log("RUN " + title);
  const stream = createWriteStream(log);
  const start = Date.now();
  const result = await new Promise(done => {
    const child = spawn(executable, args, {
      cwd, env: variables, stdio: ["ignore", "pipe", "pipe"], detached: !windows, windowsHide: !visibleWindow,
    });
    active = child;
    child.stdout.pipe(stream, { end: false });
    child.stderr.pipe(stream, { end: false });
    let expired = false;
    let failure;
    const timer = setTimeout(() => { expired = true; terminate(child); }, timeout);
    child.once("error", error => { failure = error.message; });
    child.once("close", (code, signal) => {
      clearTimeout(timer);
      active = undefined;
      stream.end(() => done({ code, signal, expired, failure }));
    });
  });
  const passed = result.code === 0 && !result.expired && !cancelled && !result.failure;
  const detail = result.failure ?? (cancelled ? "Run interrupted" : result.expired ? "Timed out and stopped owned processes"
    : "Exit " + (result.code ?? result.signal)) + " in " + ((Date.now() - start) / 1000).toFixed(1) + " s";
  record(id, title, cancelled ? "unverified" : passed ? "passed" : "failed", detail,
    process.env.GITHUB_ACTIONS ? [] : [rel(log), ...artifacts.filter(existsSync).map(rel)]);
  return passed;
}

async function nativeToolchain() {
  if (options["web-only"] || !windows) return;
  const build = resolve(root, options["native-build"] ?? "build/connected-win");
  const cache = join(build, "CMakeCache.txt");
  if (!existsSync(cache)) return;
  const source = await readFile(cache, "utf8");
  const value = key => source.match(new RegExp("^" + key + ":[^=]+=(.+)$", "m"))?.[1].trim();
  const cmake = value("CMAKE_COMMAND");
  const qt = value("Qt6_DIR");
  const clangOrGcc = value("CMAKE_CXX_COMPILER");
  const buildRoot = value("CMAKE_HOME_DIRECTORY");
  if (!cmake || !qt || !clangOrGcc || !buildRoot || resolve(buildRoot).toLowerCase() !== root.toLowerCase()) {
    throw new Error("The supplied Windows CMake build must be configured for this checkout and Qt 6.");
  }
  const windowsEnv = { ...env, PATH: [resolve(qt, "../../../bin"), dirname(clangOrGcc), env.PATH].join(delimiter),
    QT_QPA_PLATFORM: "windows", QT_QUICK_BACKEND: "software", QT_FORCE_STDERR_LOGGING: "1" };
  return { build, cmake, windowsEnv };
}

function browserResults(suites) {
  for (const suite of suites) {
    for (const spec of suite.specs ?? []) {
      for (const test of spec.tests) {
        const last = test.results.at(-1);
        const status = { passed: "passed", skipped: "skipped", failed: "failed", timedOut: "failed",
          interrupted: "unverified" }[last?.status] ?? "unverified";
        const artifacts = process.env.GITHUB_ACTIONS ? []
          : (last?.attachments ?? []).flatMap(item => item.path ? [rel(item.path)] : []);
        let detail = last ? last.duration + " ms" : "Playwright did not run this test";
        if (status === "skipped") {
          detail = test.annotations?.find(annotation => annotation.type === "skip")?.description ?? "Prerequisite absent";
        } else if (last?.error) {
          detail = process.env.GITHUB_ACTIONS ? "Reproduce locally for private diagnostic details" : last.error.message.split("\n")[0];
        }
        record("browser-" + spec.id, spec.title, status, detail, artifacts);
      }
    }
    browserResults(suite.suites ?? []);
  }
}

const gaps = [
  ["native-input", "Full Windows input coverage", "Qt tests exercise rendered controls and some controller calls. OS-level UI Automation for remaining Local and Connected owner gestures is unverified."],
  ["visual-baselines", "Reviewed pixel baselines and subjective design", "Geometry, keyboard checks and captures are automated. Approved per-platform pixel baselines, visual quality and usability judgment remain unverified."],
  ["hosted", "Hosted backend and public production connectivity", "This suite runs a real local Worker and D1. Hosted credentials, Free-plan CPU, deployed data and public URLs are outside the paused review run."],
  ["storage", "Hosted D1 and password verifier recovery", "The local snapshot covers the emulated D1 SQLite file. Hosted D1 and its separate password verifier storage require separate recovery evidence."],
  ["installer-interactive", "Interactive installer wizard and OS prompts", "MSI automation runs a quiet lifecycle in a clean VM. Wizard styling, elevation and unsigned distribution prompts require separate review."],
  ["owner", "Owner decisions and approval", "Product scope decisions, final visual acceptance and release approval require the owner."],
];

try {
  const native = await nativeToolchain();
  let nativeExe;
  if (native) {
    const { build, cmake, windowsEnv } = native;
    const built = await stage("native-build", "Build current Windows sources", cmake,
      ["--build", build, "--config", "Release", "--parallel", "3"], { cwd: root, variables: windowsEnv, timeout: 900_000 });
    if (built) {
      nativeExe = ["Release", ""].map(config => join(build, "spikes", "qtquick_p2", config, "rental_studio_qtquick_spike.exe")).find(existsSync);
      if (nativeExe) {
        const nativeArtifacts = join(reportDir, "local-windows");
        await mkdir(nativeArtifacts);
        await stage("windows-local", "Windows Local Workspace rendered analytics and navigation", nativeExe, ["--offline-parity-smoke"], {
          cwd: nativeArtifacts, variables: { ...windowsEnv, RIM_OFFLINE_SMOKE_CAPTURE: join(nativeArtifacts, "rentinmotion") },
          artifacts: [nativeArtifacts], timeout: 90_000, visibleWindow: true,
        });
      } else record("windows-local", "Windows Local Workspace", "unverified", "Qt application target is missing from the build.");
      const ctest = join(dirname(cmake), "ctest.exe");
      const junit = join(reportDir, "ctest.xml");
      await stage("ctest", "Qt and native regressions, including SQLite integrity, persistence and recovery", ctest,
        ["--test-dir", build, "-C", "Release", "--output-on-failure", "--no-tests=error", "--output-junit", junit],
        { cwd: root, variables: windowsEnv, timeout: 900_000, artifacts: [junit] });
    } else record("native", "Windows tests", "unverified", "Native build failed.");
  } else {
    record("native", "Windows Qt, Local Workspace and SQLite", "skipped", options["web-only"]
      ? "Web-only run" : "A configured Windows Qt build is needed. See --native-build.");
  }
  await stage("typecheck", "Web type checking", process.execPath, ["node_modules/typescript/bin/tsc", "--noEmit"]);
  const builtWeb = await stage("web-build", "Build current web assets", process.execPath, ["node_modules/vite/bin/vite.js", "build"]);
  if (builtWeb) {
    await stage("worker", "Worker, D1, permissions, lifecycle, reporting and design tokens", process.execPath,
      ["--test", "tests/*.test.mjs"], { timeout: 300_000 });
    const browserEnv = { ...(native?.windowsEnv ?? env) };
    if (nativeExe) browserEnv.RIM_ACCEPTANCE_NATIVE = nativeExe;
    if (!browserEnv.RIM_BROWSER_CHANNEL && windows && !process.env.CI) {
      const chrome = join(process.env.ProgramFiles ?? "C:/Program Files", "Google/Chrome/Application/chrome.exe");
      if (existsSync(chrome)) browserEnv.RIM_BROWSER_CHANNEL = "chrome";
    }
    await stage("browser", "Playwright browser and Windows interoperability journeys", process.execPath,
      ["node_modules/@playwright/test/cli.js", "test"], {
        variables: browserEnv, timeout: 950_000, artifacts: [browserReport, browserArtifacts],
      });
    if (existsSync(browserReport)) browserResults(JSON.parse(await readFile(browserReport, "utf8")).suites);
  } else record("web-journeys", "Worker and browser journeys", "unverified", "Current web assets could not be built.");

  if (options.installer && windows && !cancelled) {
    const profile = join(reportDir, "isolated-msi-profile");
    const logs = join(reportDir, "msi");
    await mkdir(profile);
    await writeFile(join(profile, "profile-sentinel.txt"), "RENTinMOTION disposable installer verification profile\n");
    await stage("installer", "MSI install, upgrade, repair, downgrade refusal and uninstall", "powershell.exe",
      ["-NoProfile", "-NonInteractive", "-File", join(root, "tools/connected-windows/Test-RENTinMOTION-Msi.ps1"),
        "-Installer", resolve(root, options.installer), "-UpgradeFixture", resolve(root, options["upgrade-fixture"]),
        "-OutputDirectory", logs, "-WorkspaceProfile", profile],
      { cwd: root, artifacts: [logs], timeout: 600_000 });
  } else record("installer", "MSI install, update, repair and uninstall", "skipped",
    "Requires pre-existing packages and a clean, elevated Windows VM. Final packaging is paused.");
} catch (error) {
  record("runner", "Acceptance runner", "failed", error.message);
} finally {
  for (const [id, title, detail] of gaps) record(id, title, "unverified", detail);
  report.finished = new Date().toISOString();
  report.result = report.results.some(item => item.status === "failed") ? "failed" : cancelled ? "interrupted" : "completed";
  const escape = value => String(value).replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]);
  const html = '<!doctype html><html lang="en"><meta charset="utf-8"><title>RENTinMOTION acceptance</title>'
    + '<style>body{font:16px system-ui;color:#17171a;margin:2rem}table{border-collapse:collapse;width:100%}td,th{text-align:left;padding:.75rem;border-bottom:1px solid #ddd}td:nth-child(2){text-transform:capitalize}.failed{color:#971b32}.passed{color:#175d43}</style>'
    + '<h1>RENTinMOTION acceptance</h1><p>' + escape(report.started) + " · " + escape(report.source.head)
    + (report.source.dirty ? " (working tree changes)" : "") + ' · <a href="report.json">JSON report</a></p>'
    + '<table><thead><tr><th>Check</th><th>Status</th><th>Detail</th><th>Evidence</th></tr></thead><tbody>'
    + report.results.map(({ title, status, detail, artifacts }) => "<tr><td>" + escape(title) + '</td><td class="' + status + '">'
      + status + "</td><td>" + escape(detail) + "</td><td>" + artifacts.map(file => '<a href="'
        + escape(file.split("/").map(encodeURIComponent).join("/")) + '">' + escape(file) + "</a>").join("<br>")
      + "</td></tr>").join("") + "</tbody></table></html>";
  await writeFile(jsonPath, JSON.stringify(report, null, 2) + "\n");
  await writeFile(join(reportDir, "index.html"), html);
  console.log("Report " + join(reportDir, "index.html"));
  process.exitCode = cancelled ? 130 : report.result === "failed" ? 1 : 0;
}
