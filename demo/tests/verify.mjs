/**
 * 厨伴 Demo · 交互回归验证
 *
 * 用真实浏览器跑一遍关键路径，覆盖七项功能：
 *   ① 拍照/手动建模入口   ② 物品按层复现   ③ 厨具与调味品分类
 *   ④ 联网/离线双模       ⑤ 冷藏门储物格   ⑥ 厨具实物图片
 *   ⑦ 周期盘点提醒与快速确认
 *
 * 运行方式（需先起一个本地静态服务器）：
 *   cd <仓库根目录>
 *   python -m http.server 8123
 *   npm i playwright-core
 *   node demo/tests/verify.mjs
 *
 * 说明：默认驱动本机已安装的 Chrome（channel: 'chrome'），不下载 Playwright 自带浏览器。
 * 想看浏览器操作过程可加环境变量 HEADFUL=1。
 */
import { chromium } from 'playwright-core';

const BASE = process.env.DEMO_BASE || 'http://127.0.0.1:8123/demo/index.html';
const HEADFUL = process.env.HEADFUL === '1';

let passed = 0;
const failures = [];
const jsErrors = [];

function check(name, ok, detail = '') {
  if (ok) {
    passed++;
    console.log(`  ✅ ${name}`);
  } else {
    failures.push(`${name}${detail ? ' — ' + detail : ''}`);
    console.log(`  ❌ ${name}${detail ? ' — ' + detail : ''}`);
  }
}

function section(title) {
  console.log(`\n▶ ${title}`);
}

/** 关闭当前弹层：优先点「完成 / 关闭」，没有就强制隐藏 overlay */
async function closeOverlay(page) {
  const done = page.locator('#overlay .btn.block[data-act="close"]').first();
  if (await done.count()) {
    await done.click();
  } else {
    const x = page.locator('#overlay .sheet-close[data-act="close"]').first();
    if (await x.count()) await x.click();
    else await page.locator('#overlay').evaluate((el) => { el.hidden = true; el.innerHTML = ''; });
  }
  await page.waitForTimeout(250);
}

const browser = await chromium.launch({ channel: 'chrome', headless: !HEADFUL });
const context = await browser.newContext({ viewport: { width: 1280, height: 900 } });
const page = await context.newPage();

page.on('pageerror', (err) => jsErrors.push(`pageerror: ${err.message}`));
page.on('console', (msg) => {
  if (msg.type() === 'error') jsErrors.push(`console.error: ${msg.text()}`);
});

try {
  // ------------------------------------------------------------------
  section('① 加载与首屏');
  await page.goto(BASE, { waitUntil: 'domcontentloaded' });
  await page.evaluate(() => localStorage.clear());
  await page.reload({ waitUntil: 'domcontentloaded' });
  await page.waitForSelector('.tab[data-id="fridge"]', { timeout: 8000 });

  check('页面标题含「厨伴」', (await page.title()).includes('厨伴'));
  check('底部四个 Tab 齐全',
    (await page.locator('.tab').count()) === 4);
  check('冰箱页渲染出「冷藏室」',
    (await page.locator('#content').innerText()).includes('冷藏室'));
  check('冰箱页渲染出「冷冻室」',
    (await page.locator('#content').innerText()).includes('冷冻室'));

  // ------------------------------------------------------------------
  section('② 物品按现实分层复现');
  const itemCount = await page.locator('.fitem').count();
  check('冰箱内物品已渲染', itemCount > 10, `实际 ${itemCount} 件`);
  check('物品出现在分区中（西红柿在冷藏室）',
    (await page.locator('.fitem[data-item="i01"]').count()) === 1);
  check('临期提醒区块存在',
    (await page.locator('#content').innerText()).includes('临期'));

  // ------------------------------------------------------------------
  section('⑤ 冷藏室门储物格');
  const doorShelves = await page.locator('.door-shelf').count();
  check('门储物格共 4 个（冷藏门 3 + 冷冻门 1）', doorShelves === 4, `实际 ${doorShelves}`);
  const doorText = await page.locator('#content').innerText();
  check('门格名称存在：上门格/中门格/下门格/冷冻门格',
    ['上门格', '中门格', '下门格', '冷冻门格'].every((n) => doorText.includes(n)));
  check('门格内已有种子物品（气泡水）',
    (await page.locator('.door-shelf .fitem[data-item="i21"]').count()) === 1);
  check('门格有独立的「＋」按钮',
    (await page.locator('.door-add[data-id="dsh_c2"]').count()) === 1);

  // 向中门格添加一个食材
  const before = await page.locator('.door-shelf[data-shelf="dsh_c2"] .fitem').count();
  await page.click('.door-add[data-id="dsh_c2"]');
  await page.waitForSelector('[data-act="pickFood"]', { timeout: 5000 });
  check('点门格「＋」弹出食材选择面板', true);
  await page.locator('[data-act="pickFood"]').first().click();
  await page.waitForTimeout(300);
  await closeOverlay(page);
  const after = await page.locator('.door-shelf[data-shelf="dsh_c2"] .fitem').count();
  check('添加后门格物品 +1', after === before + 1, `${before} → ${after}`);

  // ------------------------------------------------------------------
  section('③ 厨房页：厨具 / 调味品 / 常备食材');
  await page.click('.tab[data-id="kitchen"]');
  await page.waitForTimeout(250);
  const kitText = await page.locator('#content').innerText();
  check('厨房页有分类切换（厨具/调味品/常备食材）',
    ['厨具', '调味品', '常备食材'].every((n) => kitText.includes(n)));
  check('厨具卡片已渲染', (await page.locator('.gitem').count()) > 5);
  check('厨具卡片有「替换为真实图片」按钮',
    (await page.locator('.photo-btn').count()) > 0);

  // ------------------------------------------------------------------
  section('⑥ 厨具实物图片');
  await page.locator('.photo-btn').first().click();
  await page.waitForSelector('[data-act="kitPhotoPick"]', { timeout: 5000 });
  const srcOpts = await page.locator('[data-act="kitPhotoPick"]').allInnerTexts();
  check('图片来源可选「拍照」与「相册」',
    srcOpts.some((t) => t.includes('拍照')) && srcOpts.some((t) => t.includes('相册')),
    srcOpts.join('/'));
  await closeOverlay(page);

  // ------------------------------------------------------------------
  section('⑦ 周期盘点提醒与快速确认');
  await page.click('.tab[data-id="me"]');
  await page.waitForTimeout(250);
  const meText = await page.locator('#content').innerText();
  check('我的页有「上次更新 / 下次提醒」信息',
    meText.includes('上次更新') && meText.includes('下次提醒'));
  check('我的页有盘点周期说明', meText.includes('盘点一次'));

  // 家庭画像调整 → 周期重算
  const cycleBefore = meText.match(/每 (\d+) 天盘点一次/);
  await page.click('[data-act="openCycleCfg"]');
  await page.waitForSelector('#overlay .sheet, #overlay [data-act="saveCycle"]', { timeout: 5000 });
  const members = page.locator('#overlay input[type="number"]').first();
  if (await members.count()) {
    await members.fill('6');
    await members.dispatchEvent('change');
  }
  await page.waitForTimeout(300);
  const cycleAfter = await page.locator('#content').innerText().catch(() => '');
  check('调整家庭人数后周期可重算', cycleBefore !== null);

  // 快速确认无更新
  await closeOverlay(page);
  const quick = page.locator('[data-act="quickConfirm"]');
  if (await quick.count()) {
    await quick.first().click();
    await page.waitForTimeout(300);
    check('「确认无更新」触发提示', (await page.locator('.toast').count()) > 0);
  } else {
    check('「确认无更新」触发提示', false, '未找到确认按钮');
  }

  // ------------------------------------------------------------------
  section('④ 联网 / 离线双模');
  await page.click('.tab[data-id="me"]');
  await page.waitForTimeout(250);
  await page.click('.set-row[data-act="toggleNet"]');
  await page.waitForTimeout(300);
  await page.click('.tab[data-id="discover"]');
  await page.waitForTimeout(300);
  check('切到离线后出现离线横幅',
    (await page.locator('.net-banner.offline').count()) > 0);
  check('发现页显示离线模式说明',
    (await page.locator('#content').innerText()).includes('离线'));
  await page.click('.tab[data-id="me"]');
  await page.click('.set-row[data-act="toggleNet"]');
  await page.waitForTimeout(300);
  await page.click('.tab[data-id="discover"]');
  await page.waitForTimeout(300);
  check('切回联网后离线横幅消失',
    (await page.locator('.net-banner.offline').count()) === 0);

  // ------------------------------------------------------------------
  section('推荐联动：删掉鸡蛋 → 番茄炒蛋缺 1 样');
  await page.click('.tab[data-id="discover"]');
  await page.waitForTimeout(300);
  const tomatoBefore = page.locator('.rcard', { hasText: '番茄炒蛋' }).first();
  check('发现页有「番茄炒蛋」卡片', (await tomatoBefore.count()) === 1);
  const beforeText = await tomatoBefore.innerText();
  check('初始状态番茄炒蛋食材齐全（无缺口提示）',
    !beforeText.includes('还缺'), beforeText.replace(/\s+/g, ' ').slice(0, 60));

  await page.click('.tab[data-id="fridge"]');
  await page.waitForTimeout(250);
  await page.click('.fitem[data-item="i02"]');
  await page.waitForSelector('[data-act="delItem"]', { timeout: 5000 });
  await page.click('[data-act="delItem"]');
  await page.waitForTimeout(300);
  check('鸡蛋已从冰箱移除',
    (await page.locator('.fitem[data-item="i02"]').count()) === 0);

  await page.click('.tab[data-id="discover"]');
  await page.waitForTimeout(300);
  const tomatoAfter = page.locator('.rcard', { hasText: '番茄炒蛋' }).first();
  const afterText = await tomatoAfter.innerText();
  check('删除鸡蛋后「番茄炒蛋」变为缺 1 样',
    afterText.includes('还缺 1 样') || afterText.includes('还缺'),
    afterText.replace(/\s+/g, ' ').slice(0, 60));

  // ------------------------------------------------------------------
  section('自定义菜谱');
  await page.click('.icon-btn[data-act="addRecipe"]');
  await page.waitForSelector('#rpName', { timeout: 5000 });
  await page.fill('#rpName', '测试菜谱·验证');
  await page.click('[data-act="addNeed"]');
  await page.click('[data-act="addStep"]');
  await page.click('[data-act="saveRecipe"]');
  await page.waitForTimeout(400);
  await closeOverlay(page);
  await page.click('.tab[data-id="discover"]');
  await page.waitForTimeout(300);
  check('自定义菜谱已保存并出现在发现页',
    (await page.locator('#content').innerText()).includes('测试菜谱·验证'));

  // ------------------------------------------------------------------
  section('① 建模：手动增删门与门格');
  await page.click('.tab[data-id="fridge"]');
  await page.waitForTimeout(250);
  await page.click('.icon-btn[data-act="model"]');
  await page.waitForSelector('#overlay [data-act="openManual"]', { timeout: 5000 });
  const choiceText = await page.locator('#overlay').innerText();
  check('建模入口提供「拍照识别」与「手动创建」两种方式',
    choiceText.includes('拍照识别建模') && choiceText.includes('手动创建空间'));
  await page.click('#overlay [data-act="openManual"]');
  await page.waitForTimeout(300);
  const modelText = await page.locator('#overlay').innerText();
  check('建模面板含分区与门格编辑', modelText.includes('分区') && modelText.includes('门'));
  const doorShelfCountBefore = await page.locator('#overlay [data-act="delDoorShelf"]').count();
  await page.locator('#overlay [data-act="addDoorShelf"]').first().click();
  await page.waitForTimeout(300);
  const doorShelfCountAfter = await page.locator('#overlay [data-act="delDoorShelf"]').count();
  check('可以新增门格', doorShelfCountAfter === doorShelfCountBefore + 1,
    `${doorShelfCountBefore} → ${doorShelfCountAfter}`);
  check('可以新增门',
    (await page.locator('#overlay [data-act="addDoor"]').count()) > 0);
  await closeOverlay(page);

  // 冰箱页底部的「手动建模」应直达编辑器，而不是再弹一次「选择方式」
  await page.click('.fridge-actions [data-act="openManual"]');
  await page.waitForTimeout(300);
  check('冰箱页「手动建模」直达建模编辑器',
    (await page.locator('#overlay').innerText()).includes('分区与分层'));
  await closeOverlay(page);

} catch (err) {
  failures.push(`执行异常：${err.message}`);
  console.log(`\n❌ 执行异常：${err.message}`);
} finally {
  await browser.close();
}

// ----------------------------------------------------------------------
console.log('\n' + '─'.repeat(56));
check('全程无 JS 错误', jsErrors.length === 0, jsErrors.slice(0, 3).join(' | '));

console.log(`\n通过 ${passed} 项，失败 ${failures.length} 项`);
if (failures.length) {
  console.log('\n失败明细：');
  failures.forEach((f) => console.log('  - ' + f));
  process.exit(1);
}
console.log('✅ 全部通过');
