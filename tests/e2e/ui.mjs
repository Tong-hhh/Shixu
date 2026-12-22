import { chromium, webkit } from "playwright";
import { mkdirSync } from "node:fs";
mkdirSync("build/screenshots", { recursive: true });
import { preview } from "vite";
import assert from "node:assert/strict";
const vite = await preview({
  preview: { host: "127.0.0.1", port: 15461, strictPort: true },
});

let browser;
try {
  browser =
    process.platform === "darwin"
      ? await webkit.launch()
      : await chromium.launch({ channel: "msedge", headless: true });
  const p = await browser.newPage({
    viewport: { width: 1040, height: 745 },
    timezoneId: "Asia/Shanghai",
  });
  p.setDefaultTimeout(5000);
  p.setDefaultNavigationTimeout(20000);
  const errors = [];
  p.on("pageerror", (err) => {
    errors.push(String(err));
    console.log(err);
  });
  p.on("console", (e) => {
    if (["error", "warning"].includes(e.type()))
      console.log(e.text().slice(0, 250));
  });
  await p.clock.setFixedTime(new Date("2026-12-17T15:45:01+08:00"));
  await p.goto("http://127.0.0.1:15461/");
  const t = (x) => p.getByText(x, { exact: true }).first();
  const click = async (x) => t(x).click();
  await t("调整产品页布局").waitFor();
  await p.screenshot({
    animations: "disabled",
    path: "build/screenshots/home.png",
  });
  await click("阅读 SwiftUI 文档");
  await p.screenshot({
    animations: "disabled",
    path: "build/screenshots/edit.png",
  });
  await p.locator(".editor .tile").click();
  await p.screenshot({
    animations: "disabled",
    path: "build/screenshots/cal.png",
  });
  await click("确定");
  await click("取消");
  await click("全部任务");
  await click("月历");
  await p.screenshot({
    animations: "disabled",
    path: "build/screenshots/month.png",
  });
  await click("每日计划");
  await click("清除示例数据");
  await click("确认");
  await p.locator('[title="新建项目"]').click();
  await p.screenshot({
    animations: "disabled",
    path: "build/screenshots/project.png",
  });
  await p.locator(".name").fill("工作");
  await click("保存");
  await click("新建任务");
  await p.locator(".name").fill("团队评审");
  await click("只选时段");
  await click("添加时段");
  await p.screenshot({
    animations: "disabled",
    path: "build/screenshots/period.png",
  });
  await p.locator("textarea").fill("个人笔记");
  await click("保存");
  await t("团队评审").waitFor();
  assert.equal(await p.locator(".task").count(), 2);
  await p.locator(".check").first().click();
  await p.screenshot({
    animations: "disabled",
    path: "build/screenshots/confirm.png",
  });
  await click("确认");
  await p.locator(".done").first().waitFor();
  assert.equal(await p.locator(".done").count(), 2);
  await click("备份快照");
  await click("立即备份");
  await t("1 个项目 · 1 个任务").waitFor();
  await p.screenshot({
    animations: "disabled",
    path: "build/screenshots/backup.png",
  });
  await click("关闭");
  await click("团队评审");
  await click("删除任务");
  await click("确认");
  await p.locator(".empty").waitFor();
  await click("备份快照");
  await click("恢复此快照");
  await click("确认");
  await t("团队评审").waitFor();
  await click("长期项目");
  await click("新建长期项目");
  await p.locator(".name").fill("长期计划");
  await p.locator(".editor select").first().selectOption({ label: "指定月份" });
  await click("保存");
  await t("长期计划").waitFor();
  await p.screenshot({
    animations: "disabled",
    path: "build/screenshots/long.png",
  });
  await click("每日计划");
  await click("新建任务");
  await p.locator(".name").fill("多次会议");
  await click("查找当天空档");
  await click("添加时间");
  await click("确定");
  await click("保存");
  await t("多次会议").waitFor();
  assert.equal(
    await p.locator(".task").filter({ hasText: "多次会议" }).count(),
    2,
  );
  await p
    .locator(".task")
    .filter({ hasText: "多次会议" })
    .last()
    .locator("[title=更多操作]")
    .click();
  await click("移到明天");
  await click("未来七天");
  await t("多次会议").waitFor();
  assert.equal(
    await p.locator(".task").filter({ hasText: "多次会议" }).count(),
    1,
  );
  await click("未排期");
  await p.keyboard.press("Control+n");
  await p.locator(".name").fill("未来任务");
  await click("保存");
  await t("未来任务").waitFor();
  await p.reload();
  await click("全部任务");
  await click("列表");
  await p.locator("input[type=search]").fill("个人笔记");
  await t("团队评审").waitFor();
  assert.equal(await p.locator(".task").count(), 2);
  await click("操作日志");
  await t("新建任务").waitFor();
  await p.screenshot({
    animations: "disabled",
    path: "build/screenshots/history.png",
  });
  assert.ok(!(await p.locator(".archive").innerText()).includes("个人笔记"));
  await click("清空日志");
  await click("取消");
  assert.ok(await p.locator(".event").count());
  await click("清空日志");
  await click("确认");
  await t("暂无记录").waitFor();
  await click("关闭");
  assert.equal(await p.locator(".task").count(), 2);
  await click("工作");
  await p.locator("[title=编辑项目]").click();
  await p.locator(".name").fill("工作（修订）");
  await click("保存");
  await t("工作（修订）").waitFor();
  await p.locator("[title=编辑项目]").click();
  await click("删除项目");
  await click("确认");
  await t("团队评审").waitFor();
  assert.equal(
    await p.locator(".task").filter({ hasText: "团队评审" }).count(),
    2,
  );
  await click("每日计划");
  await click("新建任务");
  await p.locator(".editor .tile").click();
  await p.keyboard.press("Escape");
  await p.locator(".calendar").waitFor({ state: "hidden" });
  assert.ok(await p.locator(".editor").isVisible());
  await p.keyboard.press("Escape");
  await p.locator(".editor").waitFor({ state: "hidden" });
  await p.locator("[aria-label=列表字号]").selectOption("22");
  await p.reload();
  await t("团队评审").waitFor();
  assert.equal(await p.locator("[aria-label=列表字号]").inputValue(), "22");
  await click("备份快照");
  await p.locator(".archive select").selectOption("900");
  await click("删除快照");
  await click("确认");
  await p.locator(".split button").nth(1).waitFor({ state: "detached" });
  assert.equal(await p.locator(".split button").count(), 1);
  await click("关闭");
  await click("备份快照");
  assert.equal(await p.locator(".archive select").inputValue(), "900");
  assert.deepEqual(errors, []);
  console.log("UI checks passed");
} finally {
  await browser?.close();
  vite.httpServer.close();
}
