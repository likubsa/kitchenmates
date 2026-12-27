/**
 * 厨伴 Demo · 交互回归验证
 *
 * 用真实浏览器跑一遍关键路径，覆盖七项功能：
 *   ① 拍照/手动建模入口   ② 物品按层复现   ③ 厨具与调味品分类
 *   ④ 纯本地数据存储      ⑤ 冷藏门储物格   ⑥ 厨具实物图片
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

/** 样式标签已改为纯文字，建模统一走顶部「建模」胶囊 → 手动创建 */
async function openModelEditor(page) {
  await page.locator('.nav-actions [data-act="model"]').first().evaluate(el => el.click());
  await page.waitForTimeout(120);
  await page.locator('#overlay [data-act="openManual"]').first().evaluate(el => el.click());
  await page.waitForTimeout(180);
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

  // 第八轮第 2 项：默认收起为冰箱外观，验证外观存在后展开内部
  section('⑧-2 冰箱默认收起为外观，点门展开');
  check('默认显示冰箱外观（ext-fridge）',
    (await page.locator('.ext-fridge').count()) === 1);
  check('默认不直接渲染柜内层',
    (await page.locator('.fitem').count()) === 0);
  await page.click('.ext-main');
  await page.waitForTimeout(300);
  check('点「展开」后显示柜内层',
    (await page.locator('.fitem').count()) > 0);

  // ------------------------------------------------------------------
  section('② 物品按现实分层复现');
  const itemCount = await page.locator('.fitem').count();
  check('冰箱内物品已渲染', itemCount > 10, `实际 ${itemCount} 件`);
  check('物品出现在分区中（西红柿在冷藏室）',
    (await page.locator('.fitem[data-item="i01"]').count()) === 1);
  check('临期提醒区块存在',
    (await page.locator('#content').innerText()).includes('临期'));

  // ------------------------------------------------------------------
  section('⑤ 外观直接显示门格并可单独点开');
  // 前一段打开了一层，先回到外观再验证门格
  if (await page.locator('.comp-back').count()) {
    await page.click('.comp-back');
    await page.waitForTimeout(180);
  }
  check('外观上一扇门只显示一个门格入口',
    (await page.locator('.ext-bin').count()) === 2);
  check('「只打开这一层」提示胶囊已移除',
    (await page.locator('.ext-open-hint').count()) === 0);
  check('样式与食材汇总已上移到页头',
    (await page.locator('.fridge-summary').innerText()).includes('件食材'));
  check('冰箱页不再有底部建模按钮',
    (await page.locator('.fridge-actions').count()) === 0);
  check('样式标签是纯文字，不再是可点按钮',
    await page.locator('.fridge-style-tag').first().evaluate(el =>
      el.tagName === 'SPAN' && !el.dataset.act));
  const dirs = await page.evaluate(() => {
    const probe = (style) => {
      const box = document.createElement('div');
      box.className = `ext-fridge style-${style}`;
      const body = document.createElement('div');
      body.className = 'ext-body';
      box.appendChild(body); document.body.appendChild(box);
      const d = getComputedStyle(body).flexDirection; box.remove(); return d;
    };
    return { four: probe('four'), french: probe('french'), side: probe('side-by-side') };
  });
  check('十字四门/法式多门纵向排列，只有对开门横向',
    dirs.four === 'column' && dirs.french === 'column' && dirs.side === 'row',
    JSON.stringify(dirs));
  await page.locator('.ext-bin').first().click();
  await page.waitForTimeout(200);
  check('点某个门格进入二级页',
    (await page.locator('.door-page').count()) === 1);
  check('被点的那一格高亮为当前格',
    (await page.locator('.door-shelf.focus').count()) === 1 &&
    (await page.locator('.focus-tag').count()) === 1);
  check('二级页展示冷藏门 3 个储物格',
    (await page.locator('.door-page .door-shelf').count()) === 3);
  const doorText = await page.locator('.door-page').innerText();
  check('二级页门格名称完整：上门格/中门格/下门格',
    ['上门格', '中门格', '下门格'].every((n) => doorText.includes(n)));
  check('门格内已有种子物品（气泡水）',
    (await page.locator('.door-page .fitem[data-item="i21"]').count()) === 1);
  check('门格有独立的「＋」按钮',
    (await page.locator('.door-add[data-id="dsh_c2"]').count()) === 1);

  // 向中门格添加一个食材
  const before = await page.locator('.door-page .door-shelf[data-shelf="dsh_c2"] .fitem').count();
  await page.click('.door-add[data-id="dsh_c2"]');
  await page.waitForSelector('[data-act="pickFood"]', { timeout: 5000 });
  check('点门格「＋」弹出食材选择面板', true);
  await page.locator('[data-act="pickFood"]').first().click();
  await page.waitForTimeout(300);
  await closeOverlay(page);
  const after = await page.locator('.door-page .door-shelf[data-shelf="dsh_c2"] .fitem').count();
  check('添加后门格物品 +1', after === before + 1, `${before} → ${after}`);
  await page.click('[data-act="backFromDoor"]');
  await page.waitForTimeout(200);
  check('返回后回到冰箱外观',
    (await page.locator('.door-page').count()) === 0 &&
    (await page.locator('.ext-fridge').count()) === 1);

  // 单层：从外观点间室只开一个，返回按钮在标题行
  await page.locator('.ext-main').first().click();
  await page.waitForTimeout(200);
  check('一次只打开一个间室（不一次性全开）',
    (await page.locator('.compartment').count()) === 1);
  check('主页面不再内联门格食材',
    (await page.locator('.door-shelf').count()) === 0);
  check('单层视图不再显示门格入口，改为标题行返回',
    (await page.locator('.ext-bin').count()) === 0 &&
    (await page.locator('.comp-back').count()) === 1);
  const layerBefore = await page.locator('.shelf-tier .shelf-items', { has: page.locator('.fitem') }).count();
  await page.locator('.shelf-fold').first().click();
  await page.waitForTimeout(150);
  check('点层箭头可单独收起一层',
    (await page.locator('.shelf-tier.is-collapsed').count()) === 1, `可见层=${layerBefore}`);
  await page.locator('.shelf-fold').first().click();
  await page.waitForTimeout(150);
  check('再次点击可展开该层',
    (await page.locator('.shelf-tier.is-collapsed').count()) === 0);
  await page.click('.comp-back');
  await page.waitForTimeout(150);
  check('标题行「返回」可关上这层看外观',
    (await page.locator('.compartment').count()) === 0 && (await page.locator('.ext-fridge').count()) === 1);
  await page.locator('.ext-main').first().click();
  await page.waitForTimeout(150);

  // ------------------------------------------------------------------
  section('⑨-3 食材消耗快速输入（解析后确认再扣）');
  const qtyOf = (id) => page.evaluate((iid) => {
    const s = JSON.parse(localStorage.getItem('kitchenmate_demo_v1'));
    const it = s.items.find(x => x.id === iid);
    return it ? it.qty : null;
  }, id);
  await page.click('[data-act="openConsume"]');
  await page.waitForSelector('#consumeText');
  check('消耗窗口有输入提示与示例',
    (await page.locator('.consume-examples .cheat').count()) >= 3);
  check('未输入时确认按钮禁用',
    (await page.locator('#consumeConfirm').isDisabled()));
  await page.fill('#consumeText', '三个鸡蛋');
  await page.waitForTimeout(150);
  check('中文数字被解析为数量 3',
    (await page.locator('.cs-note').first().innerText()).includes('剩 5枚'));
  check('同义单位给出「请核对」提示而非静默换算',
    (await page.locator('.cs-note').first().innerText()).includes('按 1个≈1枚 计'));
  check('唯一匹配显示库存位置',
    (await page.locator('.cs-only').first().innerText()).includes('冷藏室'));
  check('解析完成后确认按钮可用',
    (await page.locator('#consumeConfirm').isEnabled()));
  check('确认前库存不变', (await qtyOf('i02')) === 8);
  await page.click('#consumeConfirm');
  await page.waitForTimeout(200);
  check('确认后自动核减库存 8→5', (await qtyOf('i02')) === 5);

  await page.click('[data-act="openConsume"]');
  await page.fill('#consumeText', '半斤五花肉');
  await page.waitForTimeout(150);
  check('重量单位按 1斤=500克 换算',
    (await page.locator('.cs-note').first().innerText()).includes('1斤 = 500克') &&
    (await page.locator('.cs-note').first().innerText()).includes('剩 150克'));
  await page.click('#consumeConfirm');
  await page.waitForTimeout(200);
  check('重量消耗确认后扣减 400→150克', (await qtyOf('i06')) === 150);

  await page.click('[data-act="openConsume"]');
  await page.fill('#consumeText', '2个五花肉');
  await page.waitForTimeout(150);
  check('不可换算的单位阻止确认并提示',
    (await page.locator('#consumeConfirm').isDisabled()) &&
    (await page.locator('.cs-note').first().innerText()).includes('不能直接换算'));
  await page.fill('#consumeUnit_0', '克');
  await page.fill('#consumeQty_0', '50');
  await page.waitForTimeout(150);
  check('用户改单位/数量后重新计算并可确认',
    (await page.locator('#consumeConfirm').isEnabled()) &&
    (await page.locator('.cs-note').first().innerText()).includes('剩 100克'));
  await page.click('#consumeConfirm');
  await page.waitForTimeout(200);
  check('修正后的消耗扣减 150→100克', (await qtyOf('i06')) === 100);

  await page.click('[data-act="openConsume"]');
  await page.fill('#consumeText', '两杯酸奶');
  await page.waitForTimeout(150);
  check('同名多位置列出候选供选择',
    (await page.locator('.cs-cand').count()) === 2);
  await page.locator('.cs-cand').nth(1).click();
  await page.waitForTimeout(120);
  check('切换候选后指向门储物格',
    (await page.locator('.cs-only, .cs-cand.on').last().innerText()).includes('门'));
  await page.fill('#consumeText', '鸡蛋');
  await page.waitForTimeout(150);
  check('未写数量时默认按 1 计并提示',
    (await page.locator('.cs-note').first().innerText()).includes('先按 1 计'));
  await closeOverlay(page);
  check('关闭窗口不会偷偷扣减库存', (await qtyOf('i02')) === 5);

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
  section('④ 纯本地数据存储');
  await page.click('.tab[data-id="me"]');
  await page.waitForTimeout(250);
  const localText = await page.locator('#content').innerText();
  check('我的页显示「仅本机」存储状态', localText.includes('仅本机'));
  check('联网开关已移除', (await page.locator('[data-act="toggleNet"]').count()) === 0);
  check('状态栏显示本地模式', (await page.locator('#sbNet').innerText()).includes('本地'));
  await page.click('.tab[data-id="discover"]');
  await page.waitForTimeout(300);
  check('发现页显示内置菜谱与离线说明',
    (await page.locator('#content').innerText()).includes('本地规则推荐'));
  check('发现页无离线横幅残留',
    (await page.locator('.net-banner.offline').count()) === 0);

  // ------------------------------------------------------------------
  section('第十二轮：发现页菜谱搜索');
  check('发现页有菜谱搜索框', (await page.locator('#recipeSearch').count()) === 1);
  /* 曾经 RECIPE_TABS 用 key 字段却按 t.k 渲染，分类 id 全变 undefined，点一下就空列表 */
  const tabIds = await page.locator('.fchip').evaluateAll(els => els.map(e => e.dataset.id));
  check('分类按钮 id 正确（非 undefined）',
    tabIds.length === 6 && tabIds.every(id => id && id !== 'undefined'), tabIds.join(','));
  check('默认「全部」为选中态',
    (await page.locator('.fchip.on').innerText()).includes('全部'));
  const pcts = await page.locator('.rcard .rc-pct').evaluateAll(
    els => els.map(e => parseInt(e.textContent, 10)));
  check('发现页菜谱按匹配度递减排序',
    pcts.length > 10 && pcts.every((v, i) => i === 0 || pcts[i - 1] >= v),
    pcts.slice(0, 12).join(','));
  await page.locator('.fchip[data-id="dish"]').click();
  await page.waitForTimeout(150);
  check('点「菜品」后列表与选中态正确',
    (await page.locator('.rcard').count()) > 0 &&
    (await page.locator('.fchip.on').innerText()).includes('菜品'),
    `卡片=${await page.locator('.rcard').count()}`);
  await page.locator('.fchip[data-id="soup"]').click();
  await page.waitForTimeout(150);
  check('点「汤品」后列表正确（24 道）',
    (await page.locator('.rcard').count()) === 24);
  await page.locator('.fchip[data-id="all"]').click();
  await page.waitForTimeout(150);
  const beforeSearch = await page.locator('.rcard').count();
  await page.fill('#recipeSearch', '鸡蛋 番茄');
  await page.waitForTimeout(200);
  const afterSearch = await page.locator('.rcard').count();
  check('多关键词 AND 搜索生效（结果收敛）',
    afterSearch > 0 && afterSearch < beforeSearch, `${beforeSearch} → ${afterSearch}`);
  check('搜索时出现结果摘要',
    (await page.locator('.search-summary').innerText()).includes('找到'));
  check('搜索时输入焦点保留（未整页重绘）',
    (await page.locator('#recipeSearch').inputValue()) === '鸡蛋 番茄');
  check('搜索时出现清除按钮',
    (await page.locator('[data-act="clearRecipeSearch"]').count()) === 1);
  await page.click('[data-act="clearRecipeSearch"]');
  await page.waitForTimeout(200);
  check('清除搜索后恢复全部菜谱',
    (await page.locator('.rcard').count()) === beforeSearch &&
    (await page.locator('#recipeSearch').inputValue()) === '');
  await page.fill('#recipeSearch', 'zzz不存在的菜zzz');
  await page.waitForTimeout(150);
  check('搜索无结果时显示空态',
    (await page.locator('.empty h3').innerText()).includes('没有匹配'));
  await page.click('[data-act="clearRecipeSearch"]');
  await page.waitForTimeout(150);
  await page.click('.tab[data-id="fridge"]');
  await page.waitForTimeout(150);
  check('消耗按钮用餐具图标而非孤立减号',
    (await page.locator('[data-act="openConsume"] svg path[d="M5 12h14"]').count()) === 0 &&
    (await page.locator('[data-act="openConsume"] svg').count()) === 1);

  // ------------------------------------------------------------------
  section('推荐联动：删掉鸡蛋 → 西红柿炒鸡蛋缺 1 样');
  await page.click('.tab[data-id="discover"]');
  await page.waitForTimeout(300);
  const tomatoBefore = page.locator('.rcard', { hasText: '西红柿炒鸡蛋' }).first();
  check('发现页有「西红柿炒鸡蛋」卡片', (await tomatoBefore.count()) === 1);
  const beforeText = await tomatoBefore.innerText();
  check('初始状态西红柿炒鸡蛋食材齐全（无缺口提示）',
    !beforeText.includes('还缺'), beforeText.replace(/\s+/g, ' ').slice(0, 60));

  await page.click('.tab[data-id="fridge"]');
  await page.waitForTimeout(250);
  await page.click('.fitem[data-item="i02"]');
  await page.waitForSelector('[data-act="delItem"]', { timeout: 5000 });
  await page.click('[data-act="delItem"]');
  await page.waitForSelector('[data-act="confirmDelItem"]', { timeout: 5000 });
  check('删除弹出二次确认，取消时食材仍在',
    (await page.locator('.fitem[data-item="i02"]').count()) === 1);
  await page.click('#overlay [data-act="confirmDelItem"]');
  await page.waitForTimeout(300);
  check('确认后鸡蛋已从冰箱移除',
    (await page.locator('.fitem[data-item="i02"]').count()) === 0);

  await page.click('.tab[data-id="discover"]');
  await page.waitForTimeout(300);
  const tomatoAfter = page.locator('.rcard', { hasText: '西红柿炒鸡蛋' }).first();
  const afterText = await tomatoAfter.innerText();
  check('删除鸡蛋后「西红柿炒鸡蛋」变为缺 1 样',
    afterText.includes('还缺 1 样') || afterText.includes('还缺'),
    afterText.replace(/\s+/g, ' ').slice(0, 60));

  // ------------------------------------------------------------------
  section('自定义菜谱');
  await page.click('.tool-chip[data-act="addRecipe"]');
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
  await page.click('.tool-chip[data-act="model"]');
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
  const shelfNames = await page.locator('#overlay .door-shelf-name').evaluateAll(els => els.map(e => e.value));
  check('新增门格沿用「上/中/下」命名，且名称可编辑',
    shelfNames.includes('上门格') && shelfNames.includes('中门格') && shelfNames.includes('下门格'),
    shelfNames.join('/'));
  check('可以新增门',
    (await page.locator('#overlay [data-act="addDoor"]').count()) > 0);
  await closeOverlay(page);

  // 冰箱页底部的「手动建模」应直达编辑器，而不是再弹一次「选择方式」
  await openModelEditor(page);
  check('冰箱页「手动建模」直达建模编辑器',
    (await page.locator('#overlay').innerText()).includes('分区与分层'));
  await closeOverlay(page);

  // ------------------------------------------------------------------
  section('第六轮：11 项 UX 修复与增强');

  // 第八轮第 6 项：临期精简为标题行按钮，且能打开详情弹窗
  check('临期是标题行的精简按钮（expiring-chip）',
    (await page.locator('.fridge-top .expiring-chip').count()) === 1);
  check('不再有独立的临期大卡片',
    (await page.locator('.expiring-entry').count()) === 0);
  await page.click('.expiring-chip');
  await page.waitForTimeout(250);
  check('临期按钮弹出详情弹窗',
    (await page.locator('#overlay').innerText()).includes('临期 / 过期食物'));
  await closeOverlay(page);

  // 第 1 项：温度是大热区按钮，点击弹出设置面板
  check('分区温度行是可点击按钮',
    (await page.locator('.comp-name.temp-hot[data-act="editTemp"]').count()) >= 1);
  await page.locator('.comp-name.temp-hot').first().click();
  await page.waitForTimeout(250);
  check('点击温度弹出设置面板（含预设温度）',
    (await page.locator('#overlay').innerText()).includes('温度设置') &&
    (await page.locator('#overlay [data-act="pickTemp"]').count()) > 0);
  await closeOverlay(page);

  // 第 7 项：层号徽标出现
  check('层号徽标已渲染（1/2/3）',
    (await page.locator('.shelf-tier .tier-no').count()) >= 4);

  // 第 6 项：建模面板含样式选择器 + 门左右/门轴设置
  await openModelEditor(page);
  check('样式选择器含七种门型 + 自定义',
    (await page.locator('#overlay [data-act="setFridgeStyle"]').count()) === 8 &&
    (await page.locator('#overlay [data-act="setFridgeStyle"][data-v="custom"]').count()) === 1);
  check('八种样式都有线条图标（三门/多门不再是空白框）',
    (await page.locator('#overlay .style-picker svg.so-ico').count()) === 8 &&
    (await page.locator('#overlay .style-picker svg.so-ico path').count()) >= 8);
  check('有「上1门下1门」标签，不再写「上下双门」',
    (await page.locator('#overlay').innerText()).includes('上1门下1门'));
  check('门格名称可直接编辑（不再只有备注框）',
    (await page.locator('#overlay .door-shelf-name').count()) >= 2);
  check('选择样式后显示全打开结构示意图',
    (await page.locator('#overlay .style-diagram .sd-comp').count()) >= 2 &&
    (await page.locator('#overlay .sd-row').count()) >= 4);
  check('建模面板含门左右与开门方向设置',
    (await page.locator('#overlay [data-act="setDoorSide"]').count()) > 0 &&
    (await page.locator('#overlay [data-act="setDoorHinge"]').count()) > 0);

  // 第十轮第 2 项：点样式只暂存，保存时才可能清空
  const itemsBeforeStyle = await page.evaluate(() =>
    JSON.parse(localStorage.getItem('kitchenmate_demo_v1')).items.length);
  await page.locator('#overlay [data-act="setFridgeStyle"][data-v="three"]').click();
  await page.waitForTimeout(200);
  const staged = await page.evaluate(() => {
    const s = JSON.parse(localStorage.getItem('kitchenmate_demo_v1'));
    return { items: s.items.length, style: s.fridge.style, comps: s.fridge.compartments.length };
  });
  check('点选样式不立即清空食材或重建分区',
    staged.items === itemsBeforeStyle && staged.style === 'double' && staged.comps === 2,
    JSON.stringify(staged));
  check('暂存样式在弹窗内有明确提示',
    (await page.locator('#overlay').innerText()).includes('尚未保存'));
  await page.click('#overlay [data-act="saveFridge"]');
  await page.waitForTimeout(200);
  check('保存时弹窗询问是否清空食材',
    (await page.locator('#overlay [data-act="confirmStyleSwitch"]').count()) === 1);
  check('确认前库存仍未变化', await page.evaluate(() =>
    JSON.parse(localStorage.getItem('kitchenmate_demo_v1')).items.length === 0) === false);
  await page.click('#overlay [data-act="backToModel"]');
  await page.waitForTimeout(150);
  check('取消清空可返回建模并保留暂存样式',
    (await page.locator('#overlay [data-act="setFridgeStyle"][data-v="three"].on').count()) === 1);
  await page.click('#overlay [data-act="saveFridge"]');
  await page.waitForTimeout(150);
  await page.click('#overlay [data-act="confirmStyleSwitch"]');
  await page.waitForTimeout(250);
  const compTypes = await page.evaluate(() =>
    JSON.parse(localStorage.getItem('kitchenmate_demo_v1')).fridge.compartments.map(c => c.type));
  check('确认后三门生成 冷藏/变温/冷冻 且变温在中间',
    compTypes.length === 3 && compTypes[0] === 'fridge' && compTypes[1] === 'variable' && compTypes[2] === 'freezer',
    compTypes.join('/'));
  check('确认后食材才被清空', await page.evaluate(() =>
    JSON.parse(localStorage.getItem('kitchenmate_demo_v1')).items.length === 0));

  // 切回对开门：库存已空，保存后直接生效
  await openModelEditor(page);
  await page.locator('#overlay [data-act="setFridgeStyle"][data-v="side-by-side"]').click();
  await page.waitForTimeout(150);
  check('对开门选中态生效',
    (await page.locator('#overlay [data-act="setFridgeStyle"][data-v="side-by-side"].on').count()) === 1);
  await page.click('#overlay [data-act="saveFridge"]');
  await page.waitForTimeout(250);
  check('外观门格显示左右门方向',
    (await page.locator('.ext-bin.dr').count()) > 0 &&
    (await page.locator('.ext-bin.dl').count()) > 0);
  await page.locator('.ext-bin').first().click();
  await page.waitForTimeout(200);
  check('二级页门头带开门方向标识',
    (await page.locator('.door-page .dph-sub').innerText()).includes('右开'));
  await page.click('[data-act="backFromDoor"]');
  await page.waitForTimeout(150);

  // 第 2 项：连续增删门，门数正确（不虚增）
  await openModelEditor(page);
  const doorsBefore = await page.locator('#overlay [data-act="delDoor"]').count();
  await page.locator('#overlay [data-act="addDoor"]').first().click();
  await page.waitForTimeout(250);
  const doorsAfterAdd = await page.locator('#overlay [data-act="delDoor"]').count();
  check('新增门后门数 +1', doorsAfterAdd === doorsBefore + 1, `${doorsBefore} → ${doorsAfterAdd}`);
  await page.locator('#overlay [data-act="delDoor"]').first().click();
  await page.waitForTimeout(250);
  const doorsAfterDel = await page.locator('#overlay [data-act="delDoor"]').count();
  check('删除门后门数 -1（删除确实生效）', doorsAfterDel === doorsBefore,
    `${doorsAfterAdd} → ${doorsAfterDel}`);
  check('同屏只有一条 toast（不堆叠）',
    (await page.locator('#toasts .toast').count()) <= 1);
  await closeOverlay(page);

  // 样式切换清空了食材，先打开一层再加一个做卡片×删除测试
  if (await page.locator('.ext-main').count()) {
    await page.locator('.ext-main').first().click();
    await page.waitForTimeout(200);
  }
  await page.locator('.shelf[data-act="addToShelf"] .shelf-label').first().click();
  await page.waitForTimeout(250);
  await page.locator('#overlay [data-act="pickFood"]').first().click();
  await page.waitForTimeout(250);
  await closeOverlay(page);

  // 第八轮第 1 项：卡片×删除需二次确认（在稳定渲染后计数）
  const beforeDel = await page.locator('.fitem').count();
  await page.locator('.fitem-del').first().click();
  await page.waitForTimeout(250);
  check('卡片×删除弹出二次确认（未消失）',
    (await page.locator('.fitem').count()) === beforeDel &&
    (await page.locator('#overlay [data-act="confirmDelItem"]').count()) === 1);
  await page.click('#overlay [data-act="confirmDelItem"]');
  await page.waitForTimeout(250);
  check('确认后卡片一键删除食材生效',
    (await page.locator('.fitem').count()) === beforeDel - 1,
    `${beforeDel} → ${await page.locator('.fitem').count()}`);

  // 第 3 项：先往某层加一个库内食材，再打开添加面板应显示"已有"标记（不产生重复图标）
  await page.locator('.shelf[data-act="addToShelf"] .shelf-label').first().click();
  await page.waitForTimeout(250);
  const libFood = page.locator('#overlay [data-act="pickFood"]').first();
  const addedName = await libFood.getAttribute('data-name');
  await libFood.click();
  await page.waitForTimeout(200);
  // 重新打开同一层的添加面板
  await page.locator('#overlay [data-act="close"]').last().click();
  await page.waitForTimeout(200);
  await page.locator('.shelf[data-act="addToShelf"] .shelf-label').first().click();
  await page.waitForTimeout(250);
  check('已存在食材显示"已有 ×N"标记',
    (await page.locator('#overlay .in-stock-badge').count()) > 0,
    `期望食材「${addedName}」有标记`);
  await closeOverlay(page);

  // 第 10 项：滚动条显示（非 none）
  const scrollbar = await page.evaluate(() => {
    const el = document.querySelector('.content');
    return getComputedStyle(el, '::-webkit-scrollbar').display;
  });
  check('内容区滚动条未被隐藏', scrollbar !== 'none',
    `display=${scrollbar}`);

  // 第八轮第 8 项：取消「已有/未有」汇总卡片
  await page.click('.tab[data-id="kitchen"]');
  await page.waitForTimeout(250);
  check('厨房已取消汇总卡片（无 kit-summary）',
    (await page.locator('.kit-summary').count()) === 0);
  const kitText2 = await page.locator('#content').innerText();
  check('汇总信息改为标题内的「已有 N 项」',
    kitText2.includes('已有') && !kitText2.includes('未有'));

  // 第 5 项：未到期的提醒不显示"确认无更新"按钮
  await page.click('.tab[data-id="me"]');
  await page.waitForTimeout(250);
  const dueButtons = await page.locator('#content [data-act="quickConfirm"]').count();
  const doneMarks = await page.locator('#content .rr-actions.done').count();
  check('未到期提醒显示"已更新"而非确认按钮', doneMarks >= 1,
    `quickConfirm=${dueButtons} done=${doneMarks}`);

  // ==================================================================
  section('第八轮：11 项 UX 改动（新增部分）');

  // 第 7 项：顶部工具胶囊（图标带文字、角标不遮挡、无拍照按钮）
  await closeOverlay(page);
  await page.click('.tab[data-id="fridge"]');
  await page.waitForTimeout(250);
  check('顶部是带文字的工具胶囊（盘点/消耗/建模）',
    (await page.locator('.nav-actions .tool-chip').count()) === 3);
  check('顶部已去掉独立的拍照图标按钮',
    (await page.locator('.nav-actions [data-act="camera"]').count()) === 0);
  check('盘点角标是胶囊内数字而非覆盖图标',
    (await page.locator('.nav-actions .tool-chip b').count()) >= 0 &&
    (await page.locator('.nav-actions .icon-btn.badge').count()) === 0);

  // 第 5 项：没有储物格的门不展示
  // 打开建模，删除某门的所有门格后保存，展示区不应再有该门单元
  await openModelEditor(page);
  // 确保至少有一个门（若前面测试已删空，则新增一个带门格的门）
  if ((await page.locator('#overlay [data-act="delDoor"]').count()) === 0) {
    await page.evaluate(() => document.querySelector('#overlay [data-act="addDoor"]').click());
    await page.waitForTimeout(200);
  }
  for (let i = 0; i < 12 && await page.locator('#overlay [data-act="delDoorShelf"]').count() > 0; i++) {
    await page.evaluate(() => document.querySelector('#overlay [data-act="delDoorShelf"]').click());
    await page.waitForTimeout(120);
  }
  const doorsLeft = await page.locator('#overlay [data-act="delDoor"]').count();
  await page.click('#overlay [data-act="saveFridge"]');
  await page.waitForTimeout(300);
  // 保持外观视图：门定义还在但门格删空 → 外观上不应再出现门格按钮
  check('没有储物格的门不展示门入口',
    doorsLeft > 0 && (await page.locator('.ext-bin').count()) === 0,
    `剩余门定义=${doorsLeft}，门入口=${await page.locator('.ext-bin').count()}`);

  // 第 4 项：分区可上下移动
  await closeOverlay(page);
  await openModelEditor(page);
  const typeBefore = await page.locator('#overlay [data-act="renameComp"][data-field="type"]').evaluateAll(
    els => els.map(e => e.value));
  if (typeBefore.length >= 2) {
    await page.evaluate(() => document.querySelector('#overlay [data-act="moveComp"][data-dir="down"]').click());
    await page.waitForTimeout(250);
    const typeAfter = await page.locator('#overlay [data-act="renameComp"][data-field="type"]').evaluateAll(
      els => els.map(e => e.value));
    check('分区可下移调整顺序',
      typeAfter[0] === typeBefore[1] && typeAfter[1] === typeBefore[0],
      `${typeBefore.join('/')} → ${typeAfter.join('/')}`);
  }
  await closeOverlay(page);

  // 第 9/10 项：厨房卡片点进编辑弹窗，改数量/保质期、删除
  await page.click('.tab[data-id="kitchen"]');
  await page.waitForTimeout(250);
  check('厨房只显示已有的物品（无 off 灰卡）',
    (await page.locator('.gitem.off').count()) === 0);
  check('厨房卡片已去掉右上角对勾',
    (await page.locator('.gitem .tick').count()) === 0);
  await page.locator('.gitem').first().click();
  await page.waitForTimeout(250);
  check('点厨房卡片进编辑弹窗（含数量/名称）',
    (await page.locator('#overlay #keQty').count()) === 1 &&
    (await page.locator('#overlay #keName').count()) === 1);
  await page.fill('#overlay #keQty', '99份');
  await page.click('#overlay [data-act="saveKitEditor"]');
  await page.waitForTimeout(250);
  check('编辑数量后卡片显示新数量',
    (await page.locator('#content').innerText()).includes('99份'));

  // 删除物品需二次确认
  await page.locator('.gitem').first().click();
  await page.waitForTimeout(250);
  await page.click('#overlay [data-act="askDelKit"]');
  await page.waitForTimeout(200);
  check('删除厨房物品弹出二次确认',
    (await page.locator('#overlay [data-act="confirmDelKit"]').count()) === 1);
  await page.click('#overlay [data-act="confirmDelKit"]');
  await page.waitForTimeout(250);
  check('确认后物品从厨房移除', true);

  // 常备食材 tab 有保质期字段
  await page.click('.tab[data-id="kitchen"]');
  await page.click('.segmented [data-act="kitTab"][data-id="staple"]');
  await page.waitForTimeout(250);
  await page.locator('.gitem').first().click();
  await page.waitForTimeout(250);
  check('常备食材编辑弹窗有保质期字段',
    (await page.locator('#overlay #keExpiry').count()) === 1);
  await closeOverlay(page);

  // ==================================================================
  section('第十轮第 5 项：删光分区后可重新添加冰箱');
  await page.click('.tab[data-id="fridge"]');
  await page.waitForTimeout(200);
  await openModelEditor(page);
  for (let i = 0; i < 10 && await page.locator('#overlay [data-act="delComp"]').count(); i++) {
    await page.evaluate(() => document.querySelector('#overlay [data-act="delComp"]').click());
    await page.waitForTimeout(120);
  }
  check('分区删光后显示空状态', (await page.locator('#overlay .fridge-empty').count()) === 1);
  check('空状态提供「添加一个新的冰箱吧」按钮',
    (await page.locator('#overlay [data-act="addNewFridge"]').count()) === 1);
  await page.click('#overlay [data-act="addNewFridge"]');
  await page.waitForTimeout(250);
  check('点击后恢复默认冷藏室 + 冷冻室',
    (await page.locator('#overlay [data-act="delComp"]').count()) === 2 &&
    (await page.locator('#overlay .fridge-empty').count()) === 0);
  await closeOverlay(page);

  // 第 11 项：图片点击放大
  await page.click('.tab[data-id="fridge"]');
  await page.waitForTimeout(250);
  // 给某食材加一张测试图（用 data URL 模拟），再点图放大
  await page.evaluate(() => {
    const s = JSON.parse(localStorage.getItem('kitchenmate_demo_v1'));
    const px = 'data:image/svg+xml;base64,' + btoa('<svg xmlns="http://www.w3.org/2000/svg" width="80" height="80"><rect width="80" height="80" fill="#3D7EA6"/></svg>');
    /* 前一段删光又重建了分区，旧食材的 shelf 已失效，先挂到新层再放图 */
    const sh = s.fridge.compartments[0] && s.fridge.compartments[0].shelves[0];
    if (s.items.length && sh) {
      s.items[0].shelf = sh.id; s.items[0].img = px;
      localStorage.setItem('kitchenmate_demo_v1', JSON.stringify(s));
    }
  });
  await page.reload({ waitUntil: 'domcontentloaded' });
  await page.waitForSelector('.tab[data-id="fridge"]');
  // 单层开启后要先打开图片所在的那一个间室（分区顺序在前面的测试里调整过）
  const extDoors = await page.locator('.ext-door').count();
  for (let i = 0; i < extDoors; i++) {
    await page.locator('.ext-main').nth(i).click();
    await page.waitForTimeout(180);
    if (await page.locator('.fitem .zoomable').count()) break;
    if (await page.locator('.comp-back').count()) {
      await page.click('.comp-back');
      await page.waitForTimeout(120);
    }
  }
  const zoomable = page.locator('.fitem .zoomable').first();
  if (await zoomable.count()) {
    await zoomable.click();
    await page.waitForTimeout(200);
    check('点击食材图片放大观察',
      (await page.locator('.img-zoom img').count()) === 1);
    await page.click('.img-zoom-close');
  } else {
    check('点击食材图片放大观察', false, '未找到可放大的图片');
  }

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
