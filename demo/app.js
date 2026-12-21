/* ============================================================
   厨伴 KitchenMate — 应用逻辑
   ============================================================ */

/* ---------- 图标 ---------- */
const I = {
  download:'<svg viewBox="0 0 24 24"><path d="M12 3v12M7 11l5 5 5-5"/><path d="M4 20h16"/></svg>',
  check:   '<svg viewBox="0 0 24 24"><path d="M4 12l5 5L20 6"/></svg>',
  fridge:  '<svg viewBox="0 0 24 24"><path d="M5 3h14v18H5z"/><path d="M5 10h14"/><path d="M8 6v2M8 13v2"/></svg>',
  camera:  '<svg viewBox="0 0 24 24"><path d="M3 8h3l2-3h8l2 3h3v11H3z"/><circle cx="12" cy="13" r="3.5"/></svg>',
  plus:    '<svg viewBox="0 0 24 24"><path d="M12 5v14M5 12h14"/></svg>',
  pot:     '<svg viewBox="0 0 24 24"><path d="M4 10h16v6a4 4 0 0 1-4 4H8a4 4 0 0 1-4-4z"/><path d="M2 10h20M9 6v4M15 6v4"/></svg>',
  sparkle: '<svg viewBox="0 0 24 24"><path d="M12 3l1.9 5.1L19 10l-5.1 1.9L12 17l-1.9-5.1L5 10l5.1-1.9z"/><path d="M18.5 15.5l.8 2.2 2.2.8-2.2.8-.8 2.2-.8-2.2-2.2-.8 2.2-.8z"/></svg>',
  user:    '<svg viewBox="0 0 24 24"><circle cx="12" cy="8" r="3.6"/><path d="M4.5 20c1.4-3.7 4-5.5 7.5-5.5s6.1 1.8 7.5 5.5"/></svg>',
  right:   '<svg viewBox="0 0 24 24"><path d="M9 5l7 7-7 7"/></svg>',
  x:       '<svg viewBox="0 0 24 24"><path d="M6 6l12 12M18 6L6 18"/></svg>',
  check:   '<svg viewBox="0 0 24 24"><path d="M4 12.5l5 5L20 6"/></svg>',
  wifi:    '<svg viewBox="0 0 24 24"><path d="M2.5 9a15 15 0 0 1 19 0"/><path d="M6 12.6a10 10 0 0 1 12 0"/><path d="M9.3 16.2a5 5 0 0 1 5.4 0"/><circle cx="12" cy="19.5" r="1" fill="currentColor" stroke="none"/></svg>',
  wifioff: '<svg viewBox="0 0 24 24"><path d="M2.5 9a15 15 0 0 1 6-3.7M16.5 6.7a15 15 0 0 1 5 2.3"/><path d="M6 12.6a10 10 0 0 1 4-2.4M14 10.3a10 10 0 0 1 4 2.3"/><path d="M9.3 16.2a5 5 0 0 1 5.4 0"/><circle cx="12" cy="19.5" r="1" fill="currentColor" stroke="none"/><path d="M3 3l18 18"/></svg>',
  trash:   '<svg viewBox="0 0 24 24"><path d="M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13"/></svg>',
  edit:    '<svg viewBox="0 0 24 24"><path d="M4 20h4L20 8l-4-4L4 16z"/></svg>',
  layers:  '<svg viewBox="0 0 24 24"><path d="M12 3l9 5-9 5-9-5z"/><path d="M3 13l9 5 9-5"/></svg>',
  clock:   '<svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="8.5"/><path d="M12 7.5V12l3 2"/></svg>',
  chef:    '<svg viewBox="0 0 24 24"><path d="M7 20h10M6.5 17h11v3h-11z"/><path d="M17.5 17c2 0 3-1.4 3-3.2 0-1.5-.9-2.8-2.2-3.3.3-2.5-1.7-4.5-4.3-4.5-1.3 0-2.6.6-3.4 1.6A4 4 0 0 0 4 10.5C4 12.3 5 17 5 17"/></svg>',
  book:    '<svg viewBox="0 0 24 24"><path d="M4 4.5A2 2 0 0 1 6 3h13v15H6a2 2 0 0 0-2 2z"/><path d="M4 18.5h15V21H6a2 2 0 0 1-2-2z"/></svg>',
  cloud:   '<svg viewBox="0 0 24 24"><path d="M7 18.5a4 4 0 0 1-.6-8A5.5 5.5 0 0 1 17 9.6a3.9 3.9 0 0 1 .4 7.8z"/></svg>',
  refresh: '<svg viewBox="0 0 24 24"><path d="M20 11a8 8 0 1 0-1.9 6.2"/><path d="M20 5v6h-6"/></svg>',
  scan:    '<svg viewBox="0 0 24 24"><path d="M4 8V5.5A1.5 1.5 0 0 1 5.5 4H8M16 4h2.5A1.5 1.5 0 0 1 20 5.5V8M20 16v2.5a1.5 1.5 0 0 1-1.5 1.5H16M8 20H5.5A1.5 1.5 0 0 1 4 18.5V16"/><path d="M3.5 12h17"/></svg>',
  grid:    '<svg viewBox="0 0 24 24"><rect x="3.5" y="3.5" width="7" height="7" rx="1.6"/><rect x="13.5" y="3.5" width="7" height="7" rx="1.6"/><rect x="3.5" y="13.5" width="7" height="7" rx="1.6"/><rect x="13.5" y="13.5" width="7" height="7" rx="1.6"/></svg>',
  minus:   '<svg viewBox="0 0 24 24"><path d="M5 12h14"/></svg>',
  eat:     '<svg viewBox="0 0 24 24"><path d="M6 3v7a3 3 0 0 0 6 0V3"/><path d="M9 3v18M17.5 3c-1.7 1.3-2.5 3.5-2.5 6.5 0 2.2.8 3.5 2.5 3.5V21"/></svg>',
  search:  '<svg viewBox="0 0 24 24"><circle cx="10.8" cy="10.8" r="6.3"/><path d="M15.5 15.5L21 21"/></svg>',
  door:    '<svg viewBox="0 0 24 24"><path d="M4 3h16v18H4z"/><path d="M4 9h16"/><path d="M4 15h16"/><path d="M16 11v2"/></svg>',
  image:   '<svg viewBox="0 0 24 24"><rect x="3" y="4" width="18" height="16" rx="2.5"/><circle cx="8.5" cy="9.5" r="1.8"/><path d="M4 17l5-5 4 4 3-2.5 4 4"/></svg>',
  photo:   '<svg viewBox="0 0 24 24"><path d="M3 8h3l2-3h8l2 3h3v11H3z"/><circle cx="12" cy="13" r="3.5"/><path d="M18 6.5l1.6-1.6"/></svg>',
  bell:    '<svg viewBox="0 0 24 24"><path d="M18 9a6 6 0 1 0-12 0c0 5-2 6-2 6h16s-2-1-2-6"/><path d="M13.7 20a2 2 0 0 1-3.4 0"/></svg>',
  users:   '<svg viewBox="0 0 24 24"><circle cx="9" cy="8" r="3.2"/><path d="M2.8 19c1.2-3.3 3.4-4.9 6.2-4.9s5 1.6 6.2 4.9"/><path d="M16 5.2a3.2 3.2 0 0 1 0 6.1"/><path d="M17.5 14.4c2.2.5 3.6 2 4.5 4.6"/></svg>',
  flame:   '<svg viewBox="0 0 24 24"><path d="M12 3s5 4.2 5 9a5 5 0 0 1-10 0c0-1.9 1-3.3 1-3.3S8 11 9 12.5c1.4-2 .3-5 3-9.5z"/></svg>',
  hand:    '<svg viewBox="0 0 24 24"><path d="M9 11V5.5a1.5 1.5 0 0 1 3 0V11m0-1.5a1.5 1.5 0 0 1 3 0V12m0-1.5a1.5 1.5 0 0 1 3 0V16a5 5 0 0 1-5 5h-1.5a5 5 0 0 1-4.2-2.3L6 15.5a1.6 1.6 0 0 1 2.5-2z"/></svg>',
  up:      '<svg viewBox="0 0 24 24"><path d="M6 14l6-6 6 6"/></svg>',
  down:    '<svg viewBox="0 0 24 24"><path d="M6 10l6 6 6-6"/></svg>',
  zoom:    '<svg viewBox="0 0 24 24"><circle cx="10.5" cy="10.5" r="6.5"/><path d="M15.5 15.5L21 21M10.5 7.5v6M7.5 10.5h6"/></svg>'
};

/* ---------- 工具 ---------- */
const $  = (s, r=document) => r.querySelector(s);
const $$ = (s, r=document) => [...r.querySelectorAll(s)];
const esc = s => String(s).replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const clone = o => JSON.parse(JSON.stringify(o));
const uid = p => p + Math.random().toString(36).slice(2, 8);

/* ============================================================
   状态
   ============================================================ */
const LS_KEY = 'kitchenmate_demo_v1';
const SCHEMA = 2;
const DAY = 86400000;

let state = load() || seedState();
/* 第九轮：冰箱页 UI 状态（不持久化）。
   - openComp  当前展开的间室 id，一次只开一个（关闭冰箱外形后仍是单层视图）
   - collapsed 当前间室内被手动收起的层 id（支持「单独开启单层」）
   - doorPage  门格二级页 { compId, doorId }；门格不再挤占主页面高度
   - focusComp 展开后需要滚动定位的间室序号 */
const ui = { openComp: null, collapsed: new Set(), doorPage: null, focusComp: null, recQuery: '' };
/* 第十轮第 2 项：样式选择先暂存，只有保存建模时才可能重建分区并清空食材 */
let pendingStyle = null;

function seedState() {
  return {
    schema: SCHEMA,
    fridge: clone(SEED_FRIDGE),
    items: clone(SEED_ITEMS),
    kitchen: clone(SEED_KITCHEN),
    recipes: (typeof RECIPES_DATA !== 'undefined' && RECIPES_DATA.recipes.length)
      ? adaptHowToCook(RECIPES_DATA) : clone(SEED_RECIPES),
    customRecipes: [],
    tab: 'fridge',
    recTab: 'all',
    kitTab: 'cookware',
    /* 家庭画像：人数与做饭频率，决定盘点周期 */
    household: { size: 2, freq: 'w3' },
    /* 各类上次盘点时间与当时记录的存量 */
    checkins: {
      fridge:    { lastAt: Date.now() - 3 * DAY,  count: 26 },
      seasoning: { lastAt: Date.now() - 12 * DAY, count: 11 },
      staple:    { lastAt: Date.now() - 16 * DAY, count: 8  },
      cookware:  { lastAt: Date.now() - 9 * DAY,  count: 12 }
    }
  };
}

function load() {
  try {
    const raw = localStorage.getItem(LS_KEY);
    if (!raw) return null;
    const s = JSON.parse(raw);
    /* 结构校验：版本不符或关键字段缺失则回退到种子数据 */
    if (s.schema !== SCHEMA) return null;
    if (!s.fridge || !s.items || !s.kitchen || !s.recipes) return null;
    if (!Array.isArray(s.customRecipes)) return null;
    /* 清除旧版本残留的联网/同步字段（本版起纯本地） */
    delete s.online; delete s.syncQueue; delete s.lastSync;
    /* 旧版本数据补齐新增字段 */
    if (!s.household) s.household = { size: 2, freq: 'w3' };
    /* 冰箱外观样式与门的左右/门轴（第六轮新增） */
    if (!s.fridge.style) s.fridge.style = 'double';
    (s.fridge.compartments || []).forEach(c => {
      (c.doors || []).forEach(d => {
        if (!d.side) d.side = 'single';
        if (!d.hinge) d.hinge = 'left';
      });
    });
    if (!s.checkins) {
      s.checkins = {
        fridge:    { lastAt: Date.now() - 3 * DAY,  count: 26 },
        seasoning: { lastAt: Date.now() - 12 * DAY, count: 11 },
        staple:    { lastAt: Date.now() - 16 * DAY, count: 8  },
        cookware:  { lastAt: Date.now() - 9 * DAY,  count: 12 }
      };
    }
    return s;
  } catch (e) { return null; }
}
function save() {
  try { localStorage.setItem(LS_KEY, JSON.stringify(state)); } catch (e) {}
}

/* 变更记录 hooks：本版纯本地运行，保留签名以兼容散落的调用点 */
function track(action, desc) {}
function nowStr() {
  const d = new Date();
  return `${String(d.getHours()).padStart(2,'0')}:${String(d.getMinutes()).padStart(2,'0')}`;
}

/* ============================================================
   储物位工具：统一处理「柜内层」与「门储物格」
   ============================================================ */

/** 遍历某个分区的全部储物位（柜内层 + 各门的门格） */
function slotsOf(comp) {
  const list = (comp.shelves || []).map(sh => ({ ...sh, kind: 'shelf', doorId: null }));
  (comp.doors || []).forEach(d => {
    (d.shelves || []).forEach(sh => list.push({ ...sh, kind: 'door', doorId: d.id, doorName: d.name }));
  });
  return list;
}

/** 全冰箱所有储物位 */
function allSlots() {
  const out = [];
  state.fridge.compartments.forEach(c => slotsOf(c).forEach(sh => out.push({ ...sh, comp: c })));
  return out;
}

/** 按 id 找到储物位及其归属（分区 / 门） */
function findSlot(shelfId) {
  for (const c of state.fridge.compartments) {
    for (const sh of slotsOf(c)) {
      if (sh.id === shelfId) return { slot: sh, comp: c, door: sh.doorId ? (c.doors || []).find(d => d.id === sh.doorId) : null };
    }
  }
  return null;
}

/** 是否门储物格 */
function isDoorSlot(shelfId) {
  const f = findSlot(shelfId);
  return !!(f && f.slot.kind === 'door');
}

/* ============================================================
   周期盘点提醒引擎
   ============================================================ */

/** 当前生效的周期参数 */
function cycleParams() {
  const hh = state.household || { size: 2, freq: 'w3' };
  const freq = COOK_FREQ.find(f => f.k === hh.freq) || COOK_FREQ[2];
  return { size: hh.size, freqKey: freq.k, freq, base: computeBaseCycle(hh.size, hh.freq) };
}

/** 某类当前的存量条数（用于判断盘点后是否有变化） */
function countOf(kind) {
  if (kind === 'fridge') return state.items.length;
  if (kind === 'seasoning') return state.kitchen.seasoning.filter(x => x.on).length;
  if (kind === 'staple') return state.kitchen.staple.filter(x => x.on).length;
  if (kind === 'cookware') return state.kitchen.cookware.filter(x => x.on).length;
  return 0;
}

/**
 * 计算某类的盘点提醒状态
 * 返回 { kind, label, cycleDays, lastAt, nextAt, daysLeft, due, overdue, delta, ... }
 */
function reminderOf(kind) {
  const def = INVENTORY_KINDS.find(k => k.k === kind);
  const cp = cycleParams();
  const cycleDays = computeCycleDays(kind, cp.size, cp.freqKey);
  const ck = state.checkins[kind] || { lastAt: 0, count: 0 };
  const lastAt = ck.lastAt || Date.now();
  const nextAt = lastAt + cycleDays * DAY;
  const daysLeft = Math.ceil((nextAt - Date.now()) / DAY);
  const cur = countOf(kind);
  return {
    kind, label: def.label, icon: def.icon,
    cycleDays, lastAt, nextAt, daysLeft,
    due: daysLeft <= 0,
    overdue: daysLeft < 0,
    /* 盘点后存量有变化 → 说明上次盘点之后被动过，提示可能有出入 */
    delta: cur - (ck.count || 0),
    curCount: cur,
    lastCount: ck.count || 0,
    status: daysLeft < 0 ? 'overdue' : daysLeft <= 1 ? 'soon' : 'ok'
  };
}

/** 全部提醒，按紧急度排序 */
function allReminders() {
  return INVENTORY_KINDS
    .map(k => reminderOf(k.k))
    .sort((a, b) => a.daysLeft - b.daysLeft);
}

/** 需要提醒的（到期或 1 天内到期） */
function pendingReminders() {
  return allReminders().filter(r => r.daysLeft <= 1);
}

/** 把上次盘点时间推到今天（用户确认「无更新」） */
function confirmNoChange(kind) {
  state.checkins[kind] = { lastAt: Date.now(), count: countOf(kind) };
  track('checkin', `确认${INVENTORY_KINDS.find(k=>k.k===kind).label}无更新`);
  save();
}

/** 完成一次盘点（用户实际改了东西） */
function completeCheckin(kind) {
  state.checkins[kind] = { lastAt: Date.now(), count: countOf(kind) };
  track('checkin', `完成${INVENTORY_KINDS.find(k=>k.k===kind).label}盘点`);
  save();
}

/* ---------- 时间格式化 ---------- */
function fmtDate(ts) {
  const d = new Date(ts);
  return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;
}
function fmtRel(ts) {
  const diff = Date.now() - ts;
  const day = Math.floor(diff / DAY);
  if (day <= 0) {
    const h = Math.floor(diff / 3600000);
    if (h <= 0) return '刚刚';
    return h + ' 小时前';
  }
  if (day === 1) return '昨天';
  if (day < 30) return day + ' 天前';
  return Math.floor(day / 30) + ' 个月前';
}
function daysText(n) {
  if (n < 0) return '已逾期 ' + Math.abs(n) + ' 天';
  if (n === 0) return '今天到期';
  if (n === 1) return '明天到期';
  return n + ' 天后';
}

/* ============================================================
   图片工具：真实图片上传（压缩为缩略图 base64，离线可用）
   ============================================================ */

/**
 * 读取图片文件并压缩成最大 320px 的 JPEG base64
 * 真实 App 中走 PhotosPicker + ImageIO 压缩 + Supabase Storage
 */
function readImageAsThumb(file, maxSize) {
  return new Promise((resolve, reject) => {
    if (!file || !file.type || !file.type.startsWith('image/')) {
      reject(new Error('不是图片文件'));
      return;
    }
    const reader = new FileReader();
    reader.onerror = () => reject(new Error('读取失败'));
    reader.onload = () => {
      const img = new Image();
      img.onerror = () => reject(new Error('解码失败'));
      img.onload = () => {
        const max = maxSize || 320;
        let { width: w, height: h } = img;
        const scale = Math.min(1, max / Math.max(w, h));
        w = Math.round(w * scale); h = Math.round(h * scale);
        const cv = document.createElement('canvas');
        cv.width = w; cv.height = h;
        const ctx = cv.getContext('2d');
        ctx.drawImage(img, 0, 0, w, h);
        resolve(cv.toDataURL('image/jpeg', 0.72));
      };
      img.src = reader.result;
    };
    reader.readAsDataURL(file);
  });
}

/** 触发系统文件选择器 */
/**
 * 唤起系统图片选择。
 * @param {Function} cb      选中文件后的回调
 * @param {boolean} camera   true = 直接调相机（capture="environment"）；
 *                           false = 相册/文件选择器。iOS Safari 主屏 PWA 上
 *                           capture 会直调原生相机，与原生 App 体验一致。
 */
function pickImageFile(cb, camera = false) {
  const inp = document.createElement('input');
  inp.type = 'file';
  inp.accept = 'image/*';
  if (camera) {
    inp.setAttribute('capture', 'environment');
  }
  inp.style.display = 'none';
  document.body.appendChild(inp);
  inp.addEventListener('change', () => {
    const f = inp.files && inp.files[0];
    document.body.removeChild(inp);
    if (f) cb(f);
  });
  inp.click();
}

/* ============================================================
   PWA 安装检测：是否以独立应用（主屏图标）运行
   ============================================================ */
function isStandalone() {
  return (window.navigator.standalone === true) ||
         (window.matchMedia && window.matchMedia('(display-mode: standalone)').matches);
}
function isiOS() {
  return /iPad|iPhone|iPod/.test(navigator.userAgent) ||
         (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
}

/* ============================================================
   推荐引擎（本地规则）
   ============================================================ */
function pantryNames() {
  const s = new Set();
  state.items.forEach(i => s.add(i.name));
  state.kitchen.staple.forEach(x => x.on && s.add(x.name));
  state.kitchen.seasoning.forEach(x => x.on && s.add(x.name));
  return s;
}
function toolNames() {
  return new Set(state.kitchen.cookware.filter(c => c.on).map(c => c.name));
}

/* 替代建议：缺少 X 时，可用 Y 顶上 */
const SUBSTITUTE = {
  '香醋':'白醋或柠檬汁', '白醋':'香醋或柠檬汁', '淀粉':'玉米淀粉或红薯淀粉',
  '牛奶':'豆浆或燕麦奶', '盐':'鸡精或调味盐', '食用油':'橄榄油或菜籽油',
  '白糖':'蜂蜜或红糖', '生抽':'酱油或味极鲜', '大蒜':'蒜粉或姜末',
  '三文鱼':'龙利鱼或鲈鱼', '牛肉末':'猪肉末或鸡胸肉末', '虾仁':'鲜虾或冷冻虾仁',
  '排骨':'鸡翅根或五花肉', '鸡蛋':'鹌鹑蛋或蛋液', '酸奶':'牛奶加柠檬汁',
  '冷冻饺子':'速冻馄饨或手擀面', '柠檬':'白醋或柠檬汁', '紫菜':'海带或裙带菜',
  '虾皮':'虾米或干贝', '花生米':'葵花籽或腰果', '干辣椒':'辣椒粉或剁椒',
  '淀粉':'土豆淀粉或玉米淀粉', '青椒':'彩椒或尖椒', '土豆':'红薯或山药',
  '胡萝卜':'白萝卜或莴笋', '五花肉':'猪肉或肥膘', '鸡胸肉':'鸡腿肉或里脊',
  '豆腐':'嫩豆腐或豆干', '牛奶':'椰奶或燕麦奶', '面粉':'糯米粉或玉米粉',
  '大米':'小米或黑米', '燕麦片':'玉米片或麦片', '红豆':'绿豆或芸豆',
  '小葱':'大葱或香葱', '生菜':'油麦菜或菠菜', '番茄':'西红柿或圣女果',
  '香油':'芝麻酱或菜籽油', '蚝油':'鱼露或鲍鱼汁', '白胡椒粉':'黑胡椒粉',
  '蛋清':'全蛋或蛋白粉', '淡奶油':'椰浆或牛奶', '椰浆':'淡奶油或牛奶',
  '西米':'糯米粉或小汤圆', '芒果':'菠萝或香蕉', '冬瓜':'丝瓜或白萝卜',
  '玉米':'甜玉米粒或土豆', '猪肉':'牛肉或羊肉', '姜':'姜粉或蒜末',
  '枸杞':'红枣或葡萄干', '八角':'香叶或桂皮', '味醂':'料酒或米酒'
};

function scoreRecipe(r, pantry, tools) {
  const need = r.need || [];
  const have = need.filter(n => pantry.has(n));
  const miss = need.filter(n => !pantry.has(n));
  const tNeed = r.tools || [];
  const tHave = tNeed.filter(t => tools.has(t));
  const tMiss = tNeed.filter(t => !tools.has(t));

  const total = need.length + tNeed.length * 0.5;
  const got   = have.length + tHave.length * 0.5;
  const pct   = total === 0 ? 0 : Math.round(got / total * 100);

  const missing = miss.map(n => ({ n, kind: 'food', sub: SUBSTITUTE[n] }))
                      .concat(tMiss.map(t => ({ n: t, kind: 'tool', sub: null })));
  const lackCount = miss.length + tMiss.length;

  return {
    pct, have, miss, tHave, tMiss, missing, lackCount,
    ready:  lackCount === 0,
    miss1:  lackCount === 1,
    status: lackCount === 0 ? 'ready' : lackCount <= 2 ? 'mid' : 'low'
  };
}

function allRecipes() {
  return state.recipes.concat(state.customRecipes);
}

function recommend(recTab) {
  const pantry = pantryNames();
  const tools  = toolNames();
  let list = allRecipes().map(r => ({ r, s: scoreRecipe(r, pantry, tools) }));

  if (recTab === 'ready') list = list.filter(x => x.s.ready);
  else if (recTab === 'miss1') list = list.filter(x => x.s.miss1);
  else if (recTab !== 'all') list = list.filter(x => x.r.cat === recTab);

  list.sort((a, b) => {
    if (b.s.pct !== a.s.pct) return b.s.pct - a.s.pct;
    return a.s.lackCount - b.s.lackCount;
  });
  return list;
}

/**
 * 与 iOS RecommendationEngine.search 同款：多关键词 AND 模糊搜索。
 * 覆盖菜名/分类/难度/食材/厨具/步骤/详情（四段 JSON 全文），全部转小写。
 */
function recipeSearchText(r) {
  const d = r.detail || {};
  const parts = [
    r.name, RECIPE_CAT[r.cat] ? RECIPE_CAT[r.cat].name : '', r.diff || '',
    ...(r.need || []), ...(r.tools || []), ...(r.steps || []),
    d.description || '', d.categoryLabel || '',
    ...((d.ingredients || []).map(x => x.name || '')),
    ...((d.optionalIngredients || []).map(x => x.name || '')),
    ...((d.prep || []).map(x => x.text || x.detail || '')),
    ...((d.ratios || []).flatMap(x => x.parts || [])),
    ...((d.cooking || []).map(x => x.text || x.detail || '')),
    ...(d.notes || [])
  ];
  return parts.join(' ').toLowerCase();
}

function searchRecipes(query, list) {
  const tokens = String(query || '').toLowerCase().split(/\s+/).filter(Boolean);
  if (!tokens.length) return list;
  return list.filter(x => {
    const hay = recipeSearchText(x.r);
    return tokens.every(t => hay.includes(t));
  });
}

/* 统计 */
function stats() {
  const pantry = pantryNames();
  const tools  = toolNames();
  let ready = 0, miss1 = 0;
  allRecipes().forEach(r => {
    const s = scoreRecipe(r, pantry, tools);
    if (s.ready) ready++;
    else if (s.miss1) miss1++;
  });
  return { ready, miss1 };
}

/* ============================================================
   渲染 — 导航
   ============================================================ */
function renderNav() {
  const nav = $('#nav');
  const map = {
    fridge: { title:'我的冰箱', sub:`${state.items.length} 件食材 · ${state.fridge.compartments.length} 个空间`, actions:'fridge' },
    kitchen:{ title:'厨房清单', sub:'厨具 · 调味品 · 常备食材', actions:'kit' },
    discover:{title:'发现', sub:'根据现有食材推荐', actions:'rec' },
    me:     { title:'我的', sub:'账号 · 同步 · 设置', actions:'me' }
  };
  const c = map[state.tab];

  let actions = '';
  if (c.actions === 'fridge') {
    const pend = pendingReminders();
    /* 第 7 项：去掉拍照按钮（冰箱页已有入口）；图标带文字；角标改为文字旁小标，不遮挡图标 */
    actions = `
      <button class="tool-chip ${pend.length ? 'has-dot' : ''}" data-act="openCheckin">
        ${I.bell}<span>盘点</span>${pend.length ? `<b>${pend.length}</b>` : ''}
      </button>
      <button class="tool-chip accent" data-act="openConsume">${I.eat}<span>消耗</span></button>
      <button class="tool-chip accent" data-act="model">${I.layers}<span>建模</span></button>`;
  } else if (c.actions === 'kit') {
    actions = `<button class="tool-chip accent" data-act="addKit">${I.plus}<span>添加</span></button>`;
  } else if (c.actions === 'rec') {
    actions = `<button class="tool-chip accent" data-act="addRecipe">${I.plus}<span>添加</span></button>`;
  } else {
    actions = `<button class="tool-chip" data-act="help">${I.user}<span>我的</span></button>`;
  }

  nav.innerHTML = `
    <div class="nav-row">
      <div>
        <div class="nav-title">${c.title}</div>
        <div class="nav-sub">${c.sub}</div>
      </div>
      <div class="nav-actions">${actions}</div>
    </div>`;
}

/* ============================================================
   渲染 — 冰箱页
   ============================================================ */
function itemChip(i) {
  const cls = i.expire < 0 ? 'expired' : (i.expire <= 2 ? 'expiring' : '');
  const warn = i.expire < 0 ? '✕' : (i.expire <= 2 ? '!' : '');
  /* 第七轮：支持食材实物缩略图；同时提供一键删除入口 */
  const avatar = i.img
    ? `<span class="chip-f sm has-photo zoomable" data-act="zoomImage" data-src="${i.img}" title="点图放大"><img src="${i.img}" alt="${esc(i.name)}"></span>`
    : `<span class="chip-f sm" style="background:${CAT[i.cat].color}">${esc(i.char)}</span>`;
  return `<div class="fitem ${cls}" draggable="true" data-item="${i.id}" data-act="itemMenu" data-id="${i.id}">
    ${avatar}
    <span>${esc(i.name)}</span>
    ${i.qty ? `<span class="qty">${esc(i.qty)}${esc(i.unit||'')}</span>` : ''}
    ${warn ? `<span class="warn">${warn}</span>` : ''}
    <button class="fitem-del" data-act="quickDelItem" data-id="${i.id}" title="删除${esc(i.name)}" aria-label="删除${esc(i.name)}">${I.x}</button>
  </div>`;
}

/** 冰箱样式 → 预设的门数量与左右布局（第六轮） */
function styleDoorPlan(style) {
  switch (style) {
    case 'single':      return [{ side: 'single', hinge: 'left',  comp: 'fridge' }];
    case 'side-by-side':return [{ side: 'left',  hinge: 'left',  comp: 'fridge' },
                                { side: 'right', hinge: 'right', comp: 'freezer' }];
    case 'four':        return [{ side: 'left',  hinge: 'left',  comp: 'fridge' },
                                { side: 'right', hinge: 'right', comp: 'fridge' }];
    case 'french':      return [{ side: 'left',  hinge: 'left',  comp: 'fridge' },
                                { side: 'right', hinge: 'right', comp: 'fridge' }];
    case 'three':       return [{ side: 'single', hinge: 'left', comp: 'fridge' },
                                { side: 'single', hinge: 'left', comp: 'variable' },
                                { side: 'single', hinge: 'left', comp: 'freezer' }];
    case 'japanese':    return [{ side: 'single', hinge: 'left', comp: 'fridge' },
                                { side: 'single', hinge: 'left', comp: 'ice_maker' },
                                { side: 'single', hinge: 'left', comp: 'freezer' },
                                { side: 'single', hinge: 'left', comp: 'crisper' }];
    default:            return null; // double / 自定义：沿用已有 doors
  }
}

/**
 * 第八轮：冰箱样式 → 分区模板（真实内部构造）。
 * 三门把「变温室」放在冷藏与冷冻中间；法式/日式按真实构造分层。
 * 返回 null 表示保留用户现有分区不改（double / 自定义）。
 */
function styleCompPlan(style) {
  const shelf = (name, note) => ({ id: uid('sh_'), name, note: note || '' });
  const door = (name, side, hinge, bins) => ({
    id: uid('door_'), name, side, hinge,
    shelves: bins.map((b, i) => ({ id: uid('dsh_'), name: b, note: '' }))
  });
  switch (style) {
    case 'single':
      return [{ id: uid('comp_'), name: '冷藏室', type: 'fridge', temp: '2~6°C',
        shelves: [shelf('上层', '熟食/开封'), shelf('下层', '生鲜'), shelf('果蔬盒', '蔬果保鲜')],
        doors: [door('主门', 'single', 'left', ['上门格', '下门格'])] }];
    case 'double':
      return [{ id: uid('comp_'), name: '冷藏室', type: 'fridge', temp: '2~6°C',
        shelves: [shelf('上层', '熟食/开封'), shelf('中层', '奶制品/蛋类'), shelf('下层', '生鲜'), shelf('果蔬抽屉', '蔬果保鲜')],
        doors: [door('冷藏门', 'single', 'left', ['上门格', '中门格', '下门格'])] },
        { id: uid('comp_'), name: '冷冻室', type: 'freezer', temp: '-18°C',
        shelves: [shelf('冷冻上层', '速冻/面点'), shelf('冷冻下层', '肉类长期')], doors: [] }];
    case 'three':
      return [{ id: uid('comp_'), name: '冷藏室', type: 'fridge', temp: '2~6°C',
        shelves: [shelf('上层', '熟食/开封'), shelf('中层', '奶制品/蛋类'), shelf('果蔬抽屉', '蔬果保鲜')],
        doors: [door('冷藏门', 'single', 'left', ['上门格', '下门格'])] },
        { id: uid('comp_'), name: '变温室', type: 'variable', temp: '-18~8°C',
        shelves: [shelf('变温抽屉', '可切冷藏/零度/软冻/冷冻')], doors: [] },
        { id: uid('comp_'), name: '冷冻室', type: 'freezer', temp: '-18°C',
        shelves: [shelf('冷冻上层', '速冻/面点'), shelf('冷冻中层', '包装食品'), shelf('冷冻下层', '肉类长期')], doors: [] }];
    case 'side-by-side':
      return [{ id: uid('comp_'), name: '冷藏室（右）', type: 'fridge', temp: '2~6°C',
        shelves: [shelf('第1层'), shelf('第2层'), shelf('第3层'), shelf('果蔬抽屉')],
        doors: [door('右门', 'right', 'right', ['上门格', '中门格', '下门格'])] },
        { id: uid('comp_'), name: '冷冻室（左）', type: 'freezer', temp: '-18°C',
        shelves: [shelf('冷冻层架'), shelf('冷冻抽屉')],
        doors: [door('左门', 'left', 'left', ['上门格', '下门格'])] }];
    case 'four':
      return [{ id: uid('comp_'), name: '冷藏室', type: 'fridge', temp: '2~6°C',
        shelves: [shelf('第1层'), shelf('第2层'), shelf('第3层'), shelf('果蔬抽屉', '高湿区')],
        doors: [door('左上门', 'left', 'left', ['上门格', '下门格']),
                door('右上门', 'right', 'right', ['上门格', '下门格'])] },
        { id: uid('comp_'), name: '变温抽屉', type: 'variable', temp: '-18~8°C',
        shelves: [shelf('变温抽屉', '母婴/干货/零度/生鲜')], doors: [] },
        { id: uid('comp_'), name: '冷冻室', type: 'freezer', temp: '-18°C',
        shelves: [shelf('左下抽屉'), shelf('右下抽屉')], doors: [] }];
    case 'french':
      return [{ id: uid('comp_'), name: '冷藏室', type: 'fridge', temp: '2~6°C',
        shelves: [shelf('第1层'), shelf('第2层'), shelf('第3层'), shelf('果蔬保湿抽屉')],
        doors: [door('左上门', 'left', 'left', ['上门格', '下门格']),
                door('右上门', 'right', 'right', ['上门格', '下门格'])] },
        { id: uid('comp_'), name: '变温抽屉', type: 'variable', temp: '-3~4°C',
        shelves: [shelf('变温区', '软冷冻/零度/冷藏')], doors: [] },
        { id: uid('comp_'), name: '冷冻室', type: 'freezer', temp: '-18°C',
        shelves: [shelf('冷冻大抽屉（上）', '成品/速冻'), shelf('冷冻大抽屉（下）', '大块肉鱼')], doors: [] }];
    case 'japanese':
      return [{ id: uid('comp_'), name: '冷藏室', type: 'fridge', temp: '2~6°C',
        shelves: [shelf('第1层'), shelf('第2层'), shelf('第3层'), shelf('真空冰温抽屉', '-1~1°C')],
        doors: [door('冷藏左门', 'left', 'left', ['上门格', '中门格', '下门格']),
                door('冷藏右门', 'right', 'right', ['上门格', '中门格', '下门格'])] },
        { id: uid('comp_'), name: '制冰室', type: 'ice_maker', temp: '-18°C',
        shelves: [shelf('储冰盒')], doors: [] },
        { id: uid('comp_'), name: '上部冷冻室', type: 'freezer', temp: '-18°C',
        shelves: [shelf('急速冷冻托盘')], doors: [] },
        { id: uid('comp_'), name: '下部冷冻室', type: 'freezer', temp: '-18°C',
        shelves: [shelf('冷冻上抽屉'), shelf('冷冻中抽屉'), shelf('冷冻下抽屉')], doors: [] },
        { id: uid('comp_'), name: '果蔬室', type: 'crisper', temp: '3~8°C',
        shelves: [shelf('蔬果双层抽屉', '高湿休眠保鲜')], doors: [] }];
    default: return null;
  }
}
function styleLabel(k) {
  if (k === 'custom') return '自定义';
  const s = (typeof FRIDGE_STYLES !== 'undefined' && FRIDGE_STYLES.find(x => x.k === k));
  return s ? s.label : '自定义';
}
/** 门朝向提示文案：以人为基准 */
/** 第十一轮第 1 项：每种门型画一个明确的线条图标，避免空白框 */
function styleIconSVG(k) {
  const box = (inner) => `<svg class="so-ico" viewBox="0 0 26 32" aria-hidden="true">
    <rect x="3" y="2" width="20" height="28" rx="2.5" fill="#EEF4F8" stroke="currentColor" stroke-width="1.8"/>
    ${inner}
  </svg>`;
  switch (k) {
    case 'single': return box(`<path d="M7 4V28M18 14h4"/>`);                       // 单门 + 把手
    case 'double': return box(`<path d="M4 16h18M18 8h3"/>`);                       // 上1门下1门
    case 'three':  return box(`<path d="M4 11h18M4 21h18"/>`);                      // 上中下三段
    case 'side-by-side': return box(`<path d="M13 3v26M7 14h2M17 14h2"/>`);          // 左右两扇
    case 'four':   return box(`<path d="M13 3v26M4 16h18"/>`);                       // 十字四门
    case 'french': return box(`<path d="M13 3v12M4 15h18M4 17h18"/>`);               // 上对开 + 下抽屉
    case 'japanese': return box(`<path d="M4 9h18M4 16h18M4 23h18"/>`);              // 多室分层
    case 'custom': return box(`<path d="M4 16h18M13 7v18" stroke-dasharray="3 2"/>`); // 自定义
    default:       return box(`<path d="M4 16h18"/>`);
  }
}

function hingeText(door) {
  const side = door.side === 'left' ? '左门' : door.side === 'right' ? '右门' : '门';
  const hinge = door.hinge === 'right' ? '右开' : '左开';
  return `${side} · ${hinge}`;
}

/**
 * 第八轮第 2 项：收起态画一台「冰箱」，点分区/门展开内部。
 * 外观按门型显示门缝布局，标注各分区温度与食材数，一眼识别「这是冰箱」。
 */
function renderFridgeExterior() {
  const f = state.fridge;
  const comps = f.compartments.map((c, ci) => {
    const n = state.items.filter(i => {
      const slot = findSlot(i.shelf);
      return slot && slot.comp.id === c.id;
    }).length;
    const type = compTypeOf(c.type);
    /* 外观上一扇门只留一格：左右门横向并排，点开二级页再看门内各格 */
    const binsHTML = (c.doors || []).filter(d => (d.shelves || []).length).map((d) => {
      const di = c.doors.indexOf(d);
      const n = (d.shelves || []).reduce((sum, sh) =>
        sum + state.items.filter(i => i.shelf === sh.id).length, 0);
      return `
      <button class="ext-bin ${d.side === 'left' ? 'dl' : d.side === 'right' ? 'dr' : ''} ${d.hinge === 'right' ? 'hinge-r' : ''}"
        data-act="openBinPage" data-ci="${ci}" data-di="${di}" data-si="0"
        title="打开${esc(d.name)}（${(d.shelves || []).length} 格 / ${n} 件）">
        <span class="eb-ico">${I.door}</span><span class="eb-name">${esc(d.name)}</span>
        <span class="eb-count ${n ? '' : 'zero'}">${n ? n + ' 件' : '空'}</span>
      </button>`;
    }).join('');
    return `<div class="ext-door ext-type-${esc(c.type)} ${ui.openComp === c.id ? 'is-open' : ''}">
      <button class="ext-main" data-act="openFridge" data-ci="${ci}" title="打开${esc(c.name)}">
        <span class="ext-door-name">${esc(c.name)}</span>
        <span class="ext-door-temp">${esc(c.temp)}</span>
        <span class="ext-door-meta">${n} 件 · ${type.label}</span>
        <span class="ext-handle ${c.type === 'freezer' ? 'low' : ''}"></span>
        ${type.freeze ? '<span class="ext-snow">❄</span>' : ''}
      </button>
      ${binsHTML ? `<div class="ext-bins">${binsHTML}</div>` : ''}
    </div>`;
  }).join('');

  return `
    <div class="ext-stage">
      <div class="ext-fridge style-${esc(f.style || 'double')}">
        <div class="ext-body">${comps}</div>
      </div>
    </div>`;
}

/**
 * 第九轮第 1/2 项：一次只打开一层。
 * - 门格不再内联在主页面，改为「门格入口」按钮，点开进二级页；
 * - 每层板可单独收起，方便只盯住某一层看。
 */
function renderOpenComp(c) {
  const fridge = state.fridge;
  const ci = fridge.compartments.indexOf(c);
  const shelfHTML = (c.shelves || []).map((sh, si) => {
    const items = state.items.filter(i => i.shelf === sh.id);
    const collapsed = ui.collapsed.has(sh.id);
    const chips = collapsed ? ''
      : (items.length ? items.map(itemChip).join('')
        : `<div class="shelf-empty">${I.grid} 拖动食材到此处 / 点击层添加</div>`);
    return `<div class="shelf shelf-tier ${collapsed ? 'is-collapsed' : ''}" data-shelf="${sh.id}" data-act="addToShelf" data-id="${sh.id}">
      <div class="shelf-label">
        <span class="tier-no">${si + 1}</span><span class="dot"></span>${esc(sh.name)}${sh.note ? ' · ' + esc(sh.note) : ''}
        <span class="shelf-num">${items.length}件</span>
        <button class="shelf-fold" data-act="foldShelf" data-id="${sh.id}"
          title="${collapsed ? '展开' : '收起'}这一层">${collapsed ? I.down : I.up}</button>
      </div>
      <div class="shelf-items">${chips}</div>
    </div>`;
  }).join('');

  const layerCount = (c.shelves || []).length + (c.doors || []).reduce((n, d) => n + (d.shelves || []).length, 0);
  return `<div class="compartment ${c.type === 'freezer' ? 'freezer' : ''}" data-comp="${c.id}">
    <div class="comp-head">
      <button class="comp-name temp-hot" data-act="editTemp" data-ci="${ci}" title="点击设置${esc(c.name)}温度">
        ${esc(c.name)} <span class="temp-edit-ico">${I.edit}</span>
      </button>
      <button class="comp-back" data-act="closeComp" title="关上这层，回到冰箱外观">${I.right}<span>返回</span></button>
      <span class="cnt">${esc(c.temp)} · ${layerCount}位</span>
    </div>
    <div class="comp-body compact">
      <div class="comp-main">${shelfHTML}</div>
    </div>
  </div>`;
}

/** 第九轮第 2 项：门格二级页 */
function renderDoorPage() {
  const dp = ui.doorPage;
  const comp = state.fridge.compartments[dp.compId];
  const door = comp && comp.doors[dp.doorId];
  if (!comp || !door) { ui.doorPage = null; return renderFridge(); }
  const title = `${comp.name} · ${door.name}`;
  const shelves = (door.shelves || []).map((sh, si) => {
    const items = state.items.filter(i => i.shelf === sh.id);
    const chips = items.length ? items.map(itemChip).join('')
      : `<div class="shelf-empty sm">这一格是空的，点右上角 ＋ 添加</div>`;
    return `<div class="shelf door-shelf ${dp.si === si ? 'focus' : ''}" data-shelf="${sh.id}">
      <div class="shelf-label"><span class="tier-no sm">${si + 1}</span><span class="dot door"></span>${esc(sh.name)}${sh.note ? ' · ' + esc(sh.note) : ''}${dp.si === si ? '<span class="focus-tag">当前格</span>' : ''}
        <span class="shelf-num">${items.length}件</span>
        <button class="door-add" data-act="addToShelf" data-id="${sh.id}" title="添加到${esc(sh.name)}">${I.plus}</button>
      </div>
      <div class="shelf-items">${chips}</div>
    </div>`;
  }).join('');

  return `
    <div class="door-page">
      <div class="door-page-nav">
        <button class="back-btn" data-act="backFromDoor">${I.right}<span>返回</span></button>
        <span class="door-page-step">门格二级页</span>
      </div>
      <div class="door-page-head">
        <div class="dph-title">${I.door} ${esc(title)}</div>
        <div class="dph-sub">${hingeText(door)} · ${(door.shelves || []).length} 个储物格 · ${state.items.filter(i => (door.shelves || []).some(sh => sh.id === i.shelf)).length} 件食材</div>
      </div>
      <div class="door-page-body">${shelves}</div>
      <div class="hint-card">
        ${I.hand}
        <div>门格里通常是饮料、酱料、鸡蛋这类高频取放的东西。点食材可改数量、换层、拍实拍图或删除；拖动食材可移入其他格。</div>
      </div>
    </div>`;
}

function renderFridge() {
  const fridge = state.fridge;
  const open = fridge.compartments.find(c => c.id === ui.openComp);
  const pend = pendingReminders();
  const expiring = state.items.filter(i => i.expire <= 2).length;
  const expiringBtn = `<button class="expiring-chip ${expiring ? 'has' : ''}" data-act="openExpiring"
      title="查看临期 / 过期食物">${I.clock} 临期${expiring ? ` <b>${expiring}</b>` : ''}</button>`;

  return `
    ${pend.length ? renderReminderStrip() : ''}
    <div class="fridge-shell style-${esc(fridge.style || 'double')}">
      <div class="fridge-top">
        <div class="fridge-heading">
          <div class="fridge-name">${I.fridge} ${esc(fridge.name)}</div>
          <div class="fridge-summary">
            <span class="fridge-style-tag" title="当前冰箱样式">${styleLabel(fridge.style)}</span>
            <span>${fridge.compartments.length} 间室 · ${state.items.length} 件食材${expiring ? ` · <b>${expiring} 临期</b>` : ''}</span>
          </div>
        </div>
        <div class="fridge-top-actions">${expiringBtn}</div>
      </div>
      ${open ? renderOpenComp(open) : renderFridgeExterior()}
    </div>
    <div class="hint-card">
      ${I.hand}
      <div>${open
        ? '点层标题右侧箭头可单独收起某层；拖动食材可换层。门格请从冰箱外观上单独点开。'
        : '点冰箱上任意一扇门的门格，可单独查看那一格；点间室名称查看柜内分层。'}</div>
    </div>`;
}

/** 第 9 项：临期详情弹窗 */
function openExpiring() {
  const list = state.items.filter(i => i.expire <= 2)
    .sort((a, b) => a.expire - b.expire);
  openSheet(`
    <div class="sheet-grab"></div>
    <div class="sheet-head">
      <div>
        <div class="sheet-title">临期 / 过期食物</div>
        <div style="font-size:11.5px;color:var(--muted);margin-top:3px">共 ${list.length} 件 · 建议优先消耗或清理</div>
      </div>
      <button class="sheet-close" data-act="close">${I.x}</button>
    </div>
    <div class="sheet-body">
      ${list.length ? `<div class="list">${list.map(i => `
        <div class="row" data-act="itemMenu" data-id="${i.id}">
          ${i.img ? `<span class="chip-f has-photo zoomable" data-act="zoomImage" data-src="${i.img}"><img src="${i.img}" alt=""></span>`
                  : `<span class="chip-f" style="background:${CAT[i.cat].color}">${esc(i.char)}</span>`}
          <div class="row-main">
            <div class="row-name">${esc(i.name)}</div>
            <div class="row-desc">${i.expire < 0 ? '已过期 ' + Math.abs(i.expire) + ' 天' : '还剩 ' + i.expire + ' 天'} · ${esc(shelfName(i.shelf))}</div>
          </div>
          <span class="row-tag ${i.expire < 0 ? 'bad' : 'warn'}">${i.expire < 0 ? '过期' : '临期'}</span>
        </div>`).join('')}</div>`
      : `<div class="empty" style="padding:30px"><p>暂无临期食材 👍</p></div>`}
    </div>
    <div class="sheet-foot">
      <button class="btn block" data-act="goDiscover">用这些菜去做菜 →</button>
    </div>`);
}

function shelfName(id) {
  for (const c of state.fridge.compartments) {
    for (const sh of slotsOf(c)) {
      if (sh.id === id) {
        return sh.kind === 'door'
          ? c.name + ' · ' + sh.doorName + ' · ' + sh.name
          : c.name + ' · ' + sh.name;
      }
    }
  }
  return '未知位置';
}

/* ============================================================
   第九轮第 3 项：食材消耗快速输入
   输入「三个鸡蛋」→ 解析数量/单位 → 匹配库存位置 → 展示换算说明
   → 用户确认后才扣减。所有非等值换算都显式提示，绝不静默改动库存。
   ============================================================ */
const CN_DIGIT = { 零:0, 〇:0, 一:1, 二:2, 两:2, 三:3, 四:4, 五:5, 六:6, 七:7, 八:8, 九:9 };
const UNIT_ALIAS = {
  '个':'个','枚':'个','只':'个','颗':'个','支':'个',
  '根':'根','条':'根','头':'个','把':'把','张':'个','片':'片',
  '盒':'盒','袋':'袋','瓶':'瓶','罐':'罐','杯':'杯','块':'块',
  'g':'克','克':'克','kg':'千克','千克':'千克','公斤':'千克',
  '斤':'斤','两':'两','ml':'毫升','毫升':'毫升','l':'升','升':'升'
};
const WEIGHT_UNIT = { '克':1, '千克':1000, '斤':500, '两':50 };
const VOLUME_UNIT = { '毫升':1, '升':1000 };
const CONSUME_ALIAS = {
  '蛋':'鸡蛋', '鸡蛋':'鸡蛋', '番茄':'西红柿', '西红柿':'西红柿',
  '土豆':'土豆', '马铃薯':'土豆', '白菜':'大白菜', '五花':'五花肉',
  '鸡胸':'鸡胸肉', '鸡肉':'鸡胸肉', '虾':'虾仁', '鱼':'三文鱼'
};
const NUM_CHARS = '[0-9]+(?:\\.[0-9]+)?|[零〇一二两三四五六七八九十百半]+';
const UNIT_CHARS = '毫升|千克|公斤|[A-Za-z]+|[个枚只颗根条头把张片盒袋瓶罐杯块支克斤两升]';

function cnToNumber(s) {
  if (!s) return null;
  if (/^[0-9]+(\.[0-9]+)?$/.test(s)) return Number(s);
  if (s === '半') return 0.5;
  let section = 0, digit = 0;
  for (const ch of s) {
    if (CN_DIGIT[ch] != null) digit = CN_DIGIT[ch];
    else if (ch === '十') { section += (digit || 1) * 10; digit = 0; }
    else if (ch === '百') { section += (digit || 1) * 100; digit = 0; }
    else return null;
  }
  return section + digit;
}

/** 数量换算：可换算返回结果与说明；不可换算或单位缺失返回 ok:false，由用户决定 */
function convertAmount(qty, from, to) {
  const a = UNIT_ALIAS[String(from || '').toLowerCase()] || String(from || '');
  const b = UNIT_ALIAS[String(to || '').toLowerCase()] || String(to || '');
  if (!b) return { ok:false, note:'库存单位为空，请先在食材卡片里补全单位' };
  if (!a) return { ok:true, value:qty, note:`未写单位，按库存单位「${to}」计` };
  /* 同义单位也要说明（个/枚、条/根等），避免用户以为系统悄悄改了口径 */
  if (a === b) return {
    ok:true, value:qty,
    note: (from && to && String(from) !== String(to))
      ? `按 1${from}≈1${to} 计，请核对` : ''
  };
  if (WEIGHT_UNIT[a] && WEIGHT_UNIT[b]) {
    const rate = WEIGHT_UNIT[a] / WEIGHT_UNIT[b];
    return { ok:true, value:Math.round(qty * rate * 100) / 100,
      note:`已换算：1${from} = ${Math.round(rate * 100) / 100}${to}` };
  }
  if (VOLUME_UNIT[a] && VOLUME_UNIT[b]) {
    const rate = VOLUME_UNIT[a] / VOLUME_UNIT[b];
    return { ok:true, value:Math.round(qty * rate * 100) / 100,
      note:`已换算：1${from} = ${Math.round(rate * 100) / 100}${to}` };
  }
  return { ok:false, note:`「${from}」和库存单位「${to}」不能直接换算，请修改数量或单位` };
}

function matchConsumeItems(name, preferUnit) {
  const key = String(name || '').replace(/[的了呀啊吧]/g, '').trim();
  const target = CONSUME_ALIAS[key] || key;
  if (!target) return [];
  const want = UNIT_ALIAS[String(preferUnit || '').toLowerCase()];
  const got = state.items.map(it => {
    let score = 0;
    if (it.name === target) score = 100;
    else if (it.name.includes(target) || target.includes(it.name)) score = 50;
    else return null;
    if (want && UNIT_ALIAS[String(it.unit || '').toLowerCase()] === want) score += 20;
    if (!isDoorSlot(it.shelf)) score += 3;
    return { it, score };
  }).filter(Boolean);
  got.sort((a, b) => b.score - a.score);
  return got.map(x => x.it);
}

/** 解析一段文本：支持「三个鸡蛋」「200克鸡胸肉」「鸡蛋3个」「鸡蛋」 */
function parseConsumeSegment(raw) {
  const text = String(raw).trim().replace(/\s+/g, '');
  if (!text) return null;
  const reA = new RegExp(`^(${NUM_CHARS})(?:(${UNIT_CHARS}))?(.+)$`);
  const reB = new RegExp(`^(.+?)(${NUM_CHARS})(?:(${UNIT_CHARS}))?$`);
  let name = text, num = '1', unit = '', partial = false;
  const a = text.match(reA);
  const b = !a && text.match(reB);
  if (a) { num = a[1]; unit = a[2] || ''; name = a[3]; }
  else if (b) { name = b[1]; num = b[2]; unit = b[3] || ''; }
  else partial = true;
  const qty = cnToNumber(num);
  if (qty == null || qty <= 0 || !name) return null;
  const matches = matchConsumeItems(name, unit);
  return {
    raw: text, name, qty, unit, matches, sel: 0,
    editQty: qty, editUnit: unit, partial
  };
}

function parseConsumeText(text) {
  return String(text || '').split(/[,，、;；\n]+/)
    .map(parseConsumeSegment).filter(Boolean).slice(0, 8);
}

let consumeDraft = [];

function consumeCalc(seg) {
  const it = seg.matches[seg.sel];
  if (!it) return { ok:false, note:'没有匹配的库存食材，试试更完整的名称' };
  const conv = convertAmount(seg.editQty, seg.editUnit, it.unit);
  if (!conv.ok) return { ok:false, note:conv.note, item:it };
  const value = Math.round(conv.value * 100) / 100;
  const after = Math.round((Number(it.qty || 0) - value) * 100) / 100;
  const notes = [];
  if (conv.note) notes.push(conv.note);
  if (seg.partial) notes.push('没识别到数量，先按 1 计');
  if (after <= 0) notes.push('扣完为 0，将从冰箱移除该食材');
  else notes.push(`库存 ${it.qty || 0}${it.unit || ''} → 剩 ${after}${it.unit || ''}`);
  return { ok:true, value, after, item:it, note:notes.join(' · ') };
}

function openConsume() {
  consumeDraft = [];
  openSheet(`
    <div class="sheet-grab"></div>
    <div class="sheet-head">
      <div>
        <div class="sheet-title">快速消耗食材</div>
        <div style="font-size:11.5px;color:var(--muted);margin-top:3px">用了什么直接说，不用翻到食材卡片里改</div>
      </div>
      <button class="sheet-close" data-act="close">${I.x}</button>
    </div>
    <div class="sheet-body">
      <div class="field">
        <label>例如</label>
        <input class="input" id="consumeText" autocomplete="off" placeholder="三个鸡蛋、200克鸡胸肉、2瓶气泡水">
        <div class="consume-examples">
          <button class="cheat" data-act="consumeExample" data-v="三个鸡蛋">三个鸡蛋</button>
          <button class="cheat" data-act="consumeExample" data-v="200克鸡胸肉">200克鸡胸肉</button>
          <button class="cheat" data-act="consumeExample" data-v="两根黄瓜">两根黄瓜</button>
          <button class="cheat" data-act="consumeExample" data-v="鸡蛋3个">鸡蛋3个</button>
        </div>
      </div>
      <div id="consumeResult"></div>
    </div>
    <div class="sheet-foot">
      <button class="btn block" id="consumeConfirm" data-act="confirmConsume" disabled>确认扣减</button>
    </div>`);
  renderConsumePreview();
}

function renderConsumePreview() {
  const box = $('#consumeResult');
  if (!box) return;
  const input = $('#consumeText');
  if (input && !consumeDraft.length && input.value) consumeDraft = parseConsumeText(input.value);
  if (!consumeDraft.length) {
    box.innerHTML = `<div class="consume-tip">${I.hand}<span>输入后这里会显示识别结果、换算说明和要扣减的库存位置；<b>点确认前不会改动任何数据</b>。</span></div>`;
    const btn = $('#consumeConfirm'); if (btn) btn.disabled = true;
    return;
  }
  box.innerHTML = consumeDraft.map((seg, i) => {
    const calc = consumeCalc(seg);
    const cands = seg.matches.map((it, j) => {
      const inDoor = isDoorSlot(it.shelf);
      return `<button class="cs-cand ${seg.sel === j ? 'on' : ''}" data-act="consumePick" data-i="${i}" data-j="${j}">
        ${inDoor ? I.door : I.fridge}<span>${esc(it.name)}</span><small>${esc(shelfName(it.shelf))} · ${esc(String(it.qty||0)+ (it.unit||''))}</small>
      </button>`;
    }).join('');
    return `<div class="consume-card ${calc.ok ? '' : 'bad'}">
      <div class="cs-top"><b>${esc(seg.raw)}</b><span>识别为 ${esc(seg.name)}</span>
        <button class="cs-del" data-act="consumeDrop" data-i="${i}" title="移除这一项">${I.x}</button></div>
      ${seg.matches.length > 1 ? `<div class="cs-cands">${cands}</div>`
        : seg.matches.length === 1 ? `<div class="cs-only">${I.fridge} 唯一匹配：${esc(shelfName(seg.matches[0].shelf))}</div>`
        : `<div class="cs-only bad-text">没找到同名食材，可在冰箱页先添加</div>`}
      <div class="cs-edit">
        <label>数量 <input class="input" type="number" step="0.5" min="0.5" value="${seg.editQty}" data-i="${i}" id="consumeQty_${i}"></label>
        <label>单位 <input class="input" value="${esc(seg.editUnit)}" placeholder="${esc((seg.matches[seg.sel]||{}).unit||'')}" data-i="${i}" id="consumeUnit_${i}"></label>
      </div>
      <div class="cs-note ${calc.ok ? '' : 'bad-text'}" id="consumeNote_${i}">${esc(calc.note)}</div>
    </div>`;
  }).join('');
  const allOk = consumeDraft.length > 0 && consumeDraft.every(s => consumeCalc(s).ok);
  const btn = $('#consumeConfirm'); if (btn) btn.disabled = !allOk;
}

/** 数量/单位改动后只刷新说明，不重建输入框，避免输入焦点丢失 */
function refreshConsumeNote(i) {
  const seg = consumeDraft[i];
  const note = $('#consumeNote_' + i);
  const card = note && note.closest('.consume-card');
  if (note && seg) {
    const calc = consumeCalc(seg);
    note.textContent = calc.note;
    note.className = 'cs-note ' + (calc.ok ? '' : 'bad-text');
    if (card) card.classList.toggle('bad', !calc.ok);
  }
  const btn = $('#consumeConfirm');
  if (btn) btn.disabled = !consumeDraft.length || !consumeDraft.every(s => consumeCalc(s).ok);
}

function confirmConsume() {
  const plan = consumeDraft.map(seg => ({ seg, calc: consumeCalc(seg) })).filter(x => x.calc.ok);
  if (!plan.length) { toast('请先输入要消耗的食材'); return; }
  let removed = 0, changed = 0;
  plan.forEach(({ seg, calc }) => {
    const it = state.items.find(x => x.id === calc.item.id);
    if (!it) return;
    if (calc.after <= 0) {
      state.items = state.items.filter(x => x.id !== it.id); removed++;
    } else {
      it.qty = calc.after; changed++;
    }
    track('use', `消耗 ${seg.editQty}${seg.editUnit || it.unit || ''}「${it.name}」`);
  });
  closeSheet(); render();
  toast(`已扣减 ${changed} 项${removed ? ` · 用完移除 ${removed} 项` : ''}`);
}

/* ============================================================
   渲染 — 厨房页
   ============================================================ */
function renderKitchen() {
  const tabs = [
    { k:'cookware',  label:'厨具',   list: state.kitchen.cookware },
    { k:'seasoning', label:'调味品', list: state.kitchen.seasoning },
    { k:'staple',    label:'常备食材', list: state.kitchen.staple }
  ];
  const cur = tabs.find(t => t.k === state.kitTab);

  /* 第 9 项：没有的不显示；去掉右上角对勾；点卡片进编辑弹窗（改数量/保质期/删除） */
  const owned = cur.list.filter(x => x.on);
  const grid = owned.map(x => `
    <div class="gitem ${x.img ? 'has-img' : ''}" data-act="editKit" data-kind="${cur.k}" data-id="${x.id}">
      ${x.img
        ? `<span class="thumb zoomable" data-act="zoomImage" data-src="${x.img}"><img src="${x.img}" alt="${esc(x.name)}"></span>`
        : `<span class="chip-f" style="background:${cur.k==='cookware'?'#3D7EA6':cur.k==='seasoning'?'#8A6BA8':'#A8894E'}">${esc(x.char || x.name[0])}</span>`}
      <div class="gn">${esc(x.name)}</div>
      <div class="gs">${x.qty ? esc(x.qty) : (cur.k === 'staple' ? '常备' : '已有')}${x.remainingDays != null ? (x.remainingDays < 0 ? ' · 过期' : ' · 剩' + x.remainingDays + '天') : ''}</div>
      ${x.img
        ? `<button class="photo-btn" data-act="zoomImage" data-src="${x.img}" title="放大查看">${I.zoom}</button>`
        : `<button class="photo-btn" data-act="kitPhoto" data-kind="${cur.k}" data-id="${x.id}" title="替换为真实图片">${I.photo}</button>`}
    </div>`).join('');

  return `
    <div class="segmented">
      ${tabs.map(t => `<button class="${t.k===state.kitTab?'on':''}" data-act="kitTab" data-id="${t.k}">${t.label} ${t.list.filter(x=>x.on).length}</button>`).join('')}
    </div>
    <div class="sec-head">
      <span class="sec-title">${cur.label} · 已有 ${owned.length} 项</span>
      <span class="sec-more" data-act="addKit">＋ 添加</span>
    </div>
    <div class="grid-items">
      ${grid}
      <div class="add-tile" data-act="addKit">${I.plus}添加</div>
    </div>
    <div class="hint-card" style="margin-top:16px">
      ${I.pot}
      <div>这里只显示<strong>已有</strong>的物品；点卡片可改数量、保质期或删除（损坏/用完了）。这些信息会直接影响推荐结果。</div>
    </div>`;
}

/* ============================================================
   渲染 — 周期盘点提醒
   ============================================================ */

/** 顶部提醒条：有到期/临期项目时显示 */
function renderReminderStrip() {
  const pend = pendingReminders();
  if (!pend.length) return '';
  const worst = pend[0];
  const label = worst.overdue ? '该盘点冰箱了' : worst.daysLeft === 0 ? '今天该盘点了' : '明天该盘点了';
  return `<div class="remind-strip ${worst.overdue ? 'urgent' : 'soon'}" data-act="openCheckin">
    <span class="rs-ico">${I.bell}</span>
    <div class="rs-body">
      <div class="rs-title">${label}</div>
      <div class="rs-desc">${pend.map(r => r.label).join('、')} 待更新 · 上次更新于 ${fmtRel(reminderOf(pend[0].kind).lastAt)}</div>
    </div>
    <span class="rs-go">${I.right}</span>
  </div>`;
}

/** 单条提醒卡片（我的页用） */
function renderReminderRow(r) {
  const cls = r.status === 'overdue' ? 'overdue' : r.status === 'soon' ? 'soon' : 'ok';
  const pill = r.overdue ? '已逾期' : r.daysLeft === 0 ? '今天' : r.daysLeft === 1 ? '明天' : r.daysLeft + ' 天后';
  /* 第 5 项：仅「到期/逾期」才出现操作按钮；未到期只显示下次时间，确认后按钮自动消失 */
  const actions = r.due
    ? `<div class="rr-actions">
        <button class="rr-btn primary" data-act="quickConfirm" data-kind="${r.kind}">确认无更新</button>
        <button class="rr-btn" data-act="openCheckin" data-kind="${r.kind}">去盘点</button>
      </div>`
    : `<div class="rr-actions done">${I.check} 已更新</div>`;

  return `<div class="remind-row">
    <div class="rr-icon ${cls}">${esc(r.icon)}</div>
    <div class="rr-main">
      <div class="rr-title">${esc(r.label)}
        <span class="rr-pill ${cls}">${pill}</span>
      </div>
      <div class="rr-desc">上次更新 ${fmtDate(r.lastAt)}（${fmtRel(r.lastAt)}） · 每 ${r.cycleDays} 天盘点一次</div>
      <div class="rr-next">下次提醒 ${fmtDate(r.nextAt)} · ${daysText(r.daysLeft)}</div>
    </div>
    ${actions}
  </div>`;
}

/**
 * 盘点页：逐类核对食材/厨具是否还在
 * 支持「全部还在」= 快速确认无更新
 */
function openCheckin(kind) {
  const target = kind || (pendingReminders()[0] && pendingReminders()[0].kind) || 'fridge';
  const cp = cycleParams();

  /* 当前该类的清单 */
  let entries = [];
  if (target === 'fridge') {
    entries = state.items.map(i => ({
      id: i.id, name: i.name, char: i.char,
      color: CAT[i.cat].color,
      desc: `${shelfName(i.shelf)} · ${i.qty || 1}${i.unit || ''}`,
      warn: i.expire <= 2 ? (i.expire < 0 ? '已过期' : `临期 ${i.expire} 天`) : ''
    }));
  } else {
    const list = state.kitchen[target] || [];
    entries = list.map(x => ({
      id: x.id, name: x.name, char: x.char,
      color: target === 'cookware' ? '#3D7EA6' : target === 'seasoning' ? '#8A6BA8' : '#A8894E',
      desc: x.qty ? '存余 ' + x.qty : (x.on ? '在用' : '暂无'),
      warn: '', img: x.img
    }));
  }

  const r = reminderOf(target);
  const def = INVENTORY_KINDS.find(k => k.k === target);

  openSheet(`
    <div class="sheet-grab"></div>
    <div class="sheet-head">
      <div>
        <div class="sheet-title">盘点${esc(def.label)}</div>
        <div style="font-size:11.5px;color:var(--muted);margin-top:3px">${cp.size} 人 · ${esc(cp.freq.label)} · 每 ${r.cycleDays} 天核对一次</div>
      </div>
      <button class="sheet-close" data-act="close">${I.x}</button>
    </div>
    <div class="sheet-body">
      <div class="checkin-meta">
        <div><span>上次更新</span><b>${fmtDate(r.lastAt)}</b><i>${fmtRel(r.lastAt)}</i></div>
        <div><span>下次提醒</span><b>${fmtDate(r.nextAt)}</b><i>${daysText(r.daysLeft)}</i></div>
      </div>

      <div class="segmented" id="checkinKindSeg" style="margin-top:14px">
        ${INVENTORY_KINDS.map(k => `<button class="${k.k===target?'on':''}" data-act="checkinKind" data-id="${k.k}">${k.label}</button>`).join('')}
      </div>

      <div class="sec-head"><span class="sec-title">逐项核对（${entries.length} 项）</span>
        <span class="sec-more" data-act="quickConfirm" data-kind="${target}">全部还在</span></div>

      <div class="checkin-list" id="checkinList">
        ${entries.map(e => `
          <div class="ci-row" data-ci-id="${e.id}" data-ci-state="on">
            <span class="row-check on">${I.check}</span>
            ${e.img ? `<span class="thumb xs"><img src="${e.img}" alt=""></span>`
                    : `<span class="chip-f sm" style="background:${e.color}">${esc(e.char || e.name[0])}</span>`}
            <div class="ci-main">
              <div class="ci-name">${esc(e.name)}</div>
              <div class="ci-desc">${esc(e.desc)}${e.warn ? ' · <span class="ci-warn">' + esc(e.warn) + '</span>' : ''}</div>
            </div>
            <span class="ci-state">在</span>
          </div>`).join('') || `<div class="empty" style="padding:22px"><p>该分类暂无条目</p></div>`}
      </div>

      <div class="hint-card" style="margin-top:14px">
        ${I.hand}
        <div>点击左侧圆圈把「已经用完 / 不在了」的物品划掉。保存时只有划掉的会被删除，其余保留；也可以直接点「全部还在」快速确认无更新。</div>
      </div>
    </div>
    <div class="sheet-foot">
      <div class="field-row">
        <button class="btn ghost" data-act="quickConfirm" data-kind="${target}">${I.check} 全部还在</button>
        <button class="btn" data-act="saveCheckin" data-kind="${target}">保存盘点结果</button>
      </div>
    </div>`);
}

/* ============================================================
   渲染 — 发现页
   ============================================================ */
function renderDiscover() {
  const st = stats();
  const list = searchRecipes(ui.recQuery, recommend(state.recTab));

  const counts = {
    all: allRecipes().length,
    dish: allRecipes().filter(r=>r.cat==='dish').length,
    soup: allRecipes().filter(r=>r.cat==='soup').length,
    dessert: allRecipes().filter(r=>r.cat==='dessert').length,
    ready: st.ready, miss1: st.miss1
  };

  const banner = `<div class="net-banner online">${I.book}<div>内置 ${allRecipes().length} 道菜谱 · 本地规则推荐，完全离线可用</div></div>`;

  const searchBox = `
    <div class="recipe-search ${ui.recQuery ? 'has-value' : ''}">
      ${I.search}<input id="recipeSearch" type="search" autocomplete="off"
        placeholder="搜菜名 / 食材 / 厨具，如 鸡蛋 番茄"
        value="${esc(ui.recQuery)}">
      ${ui.recQuery ? `<button class="rs-clear" data-act="clearRecipeSearch" title="清除搜索">${I.x}</button>` : ''}
    </div>`;

  return `
    ${banner}
    ${searchBox}
    <div class="filter-bar">
      ${RECIPE_TABS.map(t => `<button class="fchip ${state.recTab===t.key?'on':''}" data-act="recTab" data-id="${t.key}">${t.label}<span class="n">${counts[t.key]}</span></button>`).join('')}
    </div>
    <div id="recipeResults">${recipeResultsHTML(list)}</div>`;
}

/** 发现页结果区（搜索时局部替换，避免输入框失焦） */
function recipeResultsHTML(list) {
  const cards = list.map(({ r, s }) => {
    const c = RECIPE_CAT[r.cat];
    const stCls = s.ready ? 'ok' : s.status === 'mid' ? 'mid' : 'low';
    const missHTML = s.missing.length ? `
      <div class="rc-miss">
        <span class="miss-label">还缺</span>
        ${s.missing.slice(0,5).map(m => `
          <span class="miss-chip ${m.kind === 'tool' ? 'tool' : ''}">${esc(m.n)}${m.kind === 'tool' ? '（厨具）' : ''}</span>
          ${m.sub ? `<span class="miss-chip sub">可用${esc(m.sub)}替代</span>` : ''}`).join('')}
        ${s.missing.length > 5 ? `<span class="miss-label">等 ${s.missing.length} 样</span>` : ''}
      </div>` : `
      <div class="rc-miss"><span class="miss-chip have">${I.check} 食材与厨具齐全，现在就能做</span></div>`;

    return `<div class="rcard" data-act="recipeDetail" data-id="${r.id}">
      <div class="rc-top">
        <div class="rc-icon" style="background:${c.color}">${esc(r.char)}</div>
        <div style="flex:1;min-width:0">
          <div class="rc-name">${esc(r.name)}</div>
          <div class="rc-meta">
            <span>${I.clock}${r.time}分钟</span>
            <span>${I.chef}${esc(r.diff)}</span>
            <span>${c.name}</span>
            ${r.custom ? '<span style="color:var(--accent);font-weight:600">我的菜谱</span>' : ''}
          </div>
        </div>
        <div class="rc-match">
          <div class="rc-pct ${stCls}">${s.pct}<small>%</small></div>
          <div style="font-size:10px;color:var(--muted);margin-top:2px">${s.ready ? '可做' : '差' + s.lackCount + '样'}</div>
        </div>
      </div>
      <div class="rc-bar"><div class="rc-fill ${stCls}" style="width:${s.pct}%"></div></div>
      ${missHTML}
    </div>`;
  }).join('');

  return `${ui.recQuery ? `<div class="search-summary">「${esc(ui.recQuery)}」找到 ${list.length} 道菜谱</div>` : ''}
    ${cards || `<div class="empty">
      <div class="empty-ico">${I.chef}</div>
      <h3>${ui.recQuery ? '没有匹配的菜谱' : '这个筛选下暂时没有菜谱'}</h3>
      <p>${ui.recQuery ? '换个关键词，或点右侧 × 清除搜索' : '换个分类看看，或者到厨房补齐厨具与调料'}</p>
    </div>`}`;
}

/* ============================================================
   渲染 — 我的
   ============================================================ */
function renderMe() {
  const cp = cycleParams();
  return `
    <div class="profile">
      <div class="avatar">厨</div>
      <div>
        <div class="profile-name">主厨</div>
        <div class="profile-sub">已管理 ${state.items.length} 件食材 · ${allRecipes().length} 道菜谱</div>
      </div>
    </div>

    <div class="remind-panel">
      <div class="rp-head">
        <div>
          <div class="rp-title">${I.bell} 周期盘点提醒</div>
          <div class="rp-sub">按 ${cp.size} 人 · ${esc(cp.freq.label)} 自动推算周期</div>
        </div>
        <button class="rp-cfg" data-act="openCycleCfg">${I.edit} 调整</button>
      </div>
      <div class="rp-list">
        ${allReminders().map(r => renderReminderRow(r)).join('')}
      </div>
    </div>

    <div class="sync-box">
      <div class="sync-stat">
        <b>数据存储</b>
        <span class="sync-pill">仅本机</span>
      </div>
      <div class="sync-list">
        <div><span class="dt">位置</span><span>浏览器本地存储，数据不出设备</span></div>
        <div><span class="dt">网络</span><span>核心功能完全离线可用</span></div>
      </div>
    </div>

    <div class="set-group">
      <div class="set-row" data-act="goDiscover">
        <span class="set-ico">${I.sparkle}</span>
        <span class="set-label">智能推荐</span>
        <span class="set-value">本地规则引擎</span>
      </div>
      <div class="set-row" data-act="goFridge">
        <span class="set-ico">${I.fridge}</span>
        <span class="set-label">冰箱空间管理</span>
        <span class="set-value">${state.fridge.compartments.length} 个空间</span>
      </div>
      <div class="set-row" data-act="myRecipes">
        <span class="set-ico">${I.book}</span>
        <span class="set-label">我的自定义菜谱</span>
        <span class="set-value">${state.customRecipes.length} 道</span>
      </div>
      ${!isStandalone() ? `
      <div class="set-row" data-act="installPwa">
        <span class="set-ico">${I.download || I.cloud}</span>
        <span class="set-label">安装到手机主屏幕</span>
        <span class="set-value">离线可用 · 免签名</span>
      </div>` : `
      <div class="set-row">
        <span class="set-ico">${I.check || I.sparkle}</span>
        <span class="set-label">已安装到主屏幕</span>
        <span class="set-value">纯离线运行</span>
      </div>`}
    </div>

    <div class="set-group">
      <div class="set-row" data-act="exportData">
        <span class="set-ico">${I.cloud}</span>
        <span class="set-label">导出/导入数据</span>
        <span class="set-value">JSON</span>
      </div>
      <div class="set-row" data-act="resetAll">
        <span class="set-ico">${I.trash}</span>
        <span class="set-label">清空并重置</span>
        <span class="set-value"></span>
      </div>
    </div>

    <div class="small-note" style="text-align:center;margin-top:16px">
      厨伴 KitchenMate · 交互原型 v0.1<br>本 Demo 为纯前端模拟，数据保存在浏览器 localStorage
    </div>`;
}

/* ============================================================
   Tab 栏
   ============================================================ */
function renderTabs() {
  const tabs = [
    { k:'fridge',   label:'冰箱', ico:I.fridge },
    { k:'kitchen',  label:'厨房', ico:I.pot },
    { k:'discover', label:'发现', ico:I.sparkle },
    { k:'me',       label:'我的', ico:I.user }
  ];
  $('#tabbar').innerHTML = tabs.map(t => `
    <button class="tab ${state.tab===t.k?'on':''}" data-act="tab" data-id="${t.k}">
      ${t.ico}<span>${t.label}</span>
    </button>`).join('');
}

/* ============================================================
   主渲染
   ============================================================ */
function render() {
  renderNav();
  $('#content').innerHTML =
    state.tab === 'fridge'   ? (ui.doorPage ? renderDoorPage() : renderFridge()) :
    state.tab === 'kitchen'  ? renderKitchen() :
    state.tab === 'discover' ? renderDiscover() :
    renderMe();
  renderTabs();
  $('#sbNet').textContent = '本地';
  save();
}

/* ============================================================
   Toast
   ============================================================ */
let toastTimer;
function toast(msg) {
  const w = $('#toasts');
  /* 第 2/8 项：先清空旧提示与旧定时器，保证同屏只有一条、且一定会消失 */
  clearTimeout(toastTimer);
  if (w) w.innerHTML = '';
  const el = document.createElement('div');
  el.className = 'toast';
  el.textContent = msg;
  if (w) w.appendChild(el);
  toastTimer = setTimeout(() => {
    if (!el.isConnected) return;
    el.style.opacity = '0'; el.style.transition = '.3s';
    setTimeout(() => el.remove(), 300);
  }, 2100);
}

/* ============================================================
   覆盖层 / 底部弹窗
   ============================================================ */
function openSheet(html) {
  const ov = $('#overlay');
  ov.hidden = false;
  ov.innerHTML = `<div class="sheet">${html}</div>`;
}
function closeSheet() {
  const ov = $('#overlay');
  ov.hidden = true;
  ov.innerHTML = '';
}
function openFull(html) {
  const ov = $('#overlay');
  ov.hidden = false;
  ov.innerHTML = html;
}

/* ---------- 物品菜单 ---------- */
function openItemMenu(id) {
  const it = state.items.find(x => x.id === id);
  if (!it) return;
  const c = CAT[it.cat];

  const shelves = [];
  state.fridge.compartments.forEach(cp => {
    slotsOf(cp).forEach(sh => {
      const isDoor = sh.kind === 'door';
      shelves.push(`<div class="row ${isDoor ? 'is-door' : ''}" data-act="moveItem" data-id="${it.id}" data-shelf="${sh.id}">
        <span class="chip-f sm" style="background:${sh.id===it.shelf?'var(--accent)':isDoor?'#7E96A6':'#B9C6CF'}">${isDoor?I.door:esc(sh.name[0])}</span>
        <div class="row-main">
          <div class="row-name">${esc(cp.name)} · ${isDoor ? esc(sh.doorName) + ' · ' + esc(sh.name) : esc(sh.name)}</div>
          <div class="row-desc">${esc(sh.note||'') || (isDoor ? '门储物格' : '')}</div>
        </div>
        ${sh.id===it.shelf ? `<span class="row-tag ok">当前</span>` : `<span class="row-tag">移入</span>`}
      </div>`);
    });
  });

  openSheet(`
    <div class="sheet-grab"></div>
    <div class="sheet-head">
      <div class="sheet-title">${esc(it.name)}</div>
      <button class="sheet-close" data-act="close">${I.x}</button>
    </div>
    <div class="sheet-body">
      <div class="card" style="padding:13px;display:flex;gap:12px;align-items:center">
        ${it.img
          ? `<span class="chip-f lg has-photo zoomable" data-act="zoomImage" data-src="${it.img}" title="点图放大"><img src="${it.img}" alt="${esc(it.name)}"></span>`
          : `<span class="chip-f lg" style="background:${c.color}">${esc(it.char)}</span>`}
        <div style="flex:1">
          <div style="font-size:14px;font-weight:600">${esc(it.name)}</div>
          <div style="font-size:11.5px;color:var(--muted);margin-top:3px">
            ${c.name} · ${esc(shelfName(it.shelf))} · ${it.expire<0?'已过期':('保质 '+it.expire+' 天')}
          </div>
        </div>
      </div>
      <!-- 第 7 项：食材实物缩略图，便于对应真实冰箱内的东西 -->
      <div class="field-row" style="margin-top:12px">
        <button class="btn ghost sm" data-act="itemPhoto" data-id="${it.id}" data-src="camera">${I.camera} 拍实物</button>
        <button class="btn ghost sm" data-act="itemPhoto" data-id="${it.id}" data-src="album">${I.image} 相册</button>
        ${it.img ? `<button class="btn ghost sm" data-act="itemPhotoRemove" data-id="${it.id}">${I.trash} 移除</button>` : ''}
      </div>

      <div class="field" style="margin-top:16px">
        <label>数量</label>
        <div class="field-row">
          <input class="input" type="number" id="qtyInput" value="${it.qty}" min="0">
          <input class="input" id="unitInput" value="${esc(it.unit||'')}" placeholder="单位">
        </div>
      </div>
      <div class="field">
        <label>保鲜期（天）</label>
        <input class="input" type="number" id="expInput" value="${it.expire}">
      </div>
      <div class="field">
        <label>存放位置</label>
        <div class="list" style="gap:6px">${shelves}</div>
      </div>
    </div>
    <div class="sheet-foot">
      <div class="field-row">
        <button class="btn ghost" data-act="delItem" data-id="${it.id}">${I.trash} 删除</button>
        <button class="btn" data-act="saveItem" data-id="${it.id}">保存修改</button>
      </div>
    </div>`);
}

/* ---------- 新增物品到某层 ---------- */
function openAddItem(shelfId) {
  const cand = FOOD_LIBRARY;
  openSheet(`
    <div class="sheet-grab"></div>
    <div class="sheet-head">
      <div>
        <div class="sheet-title">添加到 ${esc(shelfName(shelfId))}</div>
        <div style="font-size:11.5px;color:var(--muted);margin-top:3px">选择已有食材或自定义新增</div>
      </div>
      <button class="sheet-close" data-act="close">${I.x}</button>
    </div>
    <div class="sheet-body">
      <div class="field">
        <label>搜索食材</label>
        <input class="input" id="foodSearch" placeholder="输入名称，如 西兰花 / 鸡蛋">
      </div>
      <div class="field">
        <label>常用食材</label>
        <div class="grid-items" id="foodGrid" style="grid-template-columns:repeat(4,1fr)">
          ${cand.map(f => {
            /* 第 3 项：同格同名只累加数量，这里标出已有数量，避免误以为加出了重复图标 */
            const exist = state.items.find(x => x.name === f.name && x.shelf === shelfId);
            return `<div class="gitem ${exist ? 'in-stock' : ''}" data-act="pickFood" data-name="${esc(f.name)}" data-char="${esc(f.char)}" data-cat="${f.cat}">
              <span class="chip-f sm" style="background:${CAT[f.cat].color}">${esc(f.char)}</span>
              <div class="gn" style="font-size:11px">${esc(f.name)}</div>
              ${exist ? `<span class="in-stock-badge">已有 ×${exist.qty || 1} · 再加</span>` : ''}
            </div>`;
          }).join('')}
        </div>
      </div>
      <div class="field">
        <label>自定义新增</label>
        <div class="field-row">
          <input class="input" id="newFood" placeholder="食材名称">
          <input class="input" id="newQty" placeholder="数量" style="max-width:88px">
        </div>
        <button class="btn block sm" style="margin-top:9px" data-act="customFood" data-shelf="${shelfId}">${I.plus} 添加自定义食材</button>
      </div>
    </div>
    <div class="sheet-foot">
      <button class="btn block" data-act="close">完成</button>
    </div>`);
  openAddItem._shelf = shelfId;
}

/* ---------- 建模：拍照 / 手动 ---------- */
function openModelChoice() {
  openSheet(`
    <div class="sheet-grab"></div>
    <div class="sheet-head">
      <div>
        <div class="sheet-title">建模冰箱空间</div>
        <div style="font-size:11.5px;color:var(--muted);margin-top:3px">选择方式开始</div>
      </div>
      <button class="sheet-close" data-act="close">${I.x}</button>
    </div>
    <div class="sheet-body">
      <div class="camera-pick">
        <div class="cam-opt" data-act="openCamera">
          ${I.camera}<b>拍照识别建模</b><small>拍摄冰箱内部，自动识别空间分层</small>
        </div>
        <div class="cam-opt" data-act="openManual">
          ${I.grid}<b>手动创建空间</b><small>自定义冷冻/冷藏室与层数</small>
        </div>
      </div>
      <div class="hint-card" style="margin-top:14px">
        ${I.sparkle}
        <div>拍照识别在真机上使用 VisionKit 实时物体检测 + 自定义空间分割模型；本 Demo 以模拟动画演示交互流程。</div>
      </div>
    </div>`);
}

/* ---------- 拍照识别流程 ---------- */
let scanTimer = null;
function openCamera() {
  openFull(`
    <div class="scan">
      <div class="scan-view">
        <div class="scan-grid"><div></div><div></div><div></div><div></div></div>
        <div class="scan-laser"></div>
        <div class="scan-hint">将摄像头对准冰箱内部，识别分层结构</div>
      </div>
      <div class="scan-bar">
        <div>
          <div class="scan-title">识别冰箱结构</div>
          <div class="scan-sub" id="scanSub">自动检测横向隔板与冷冻/冷藏分区</div>
        </div>
        <button class="shutter" id="shutter" data-act="doScan"></button>
      </div>
    </div>`);
}

function doScan() {
  const sub = $('#scanSub');
  const sh = $('#shutter');
  if (!sub) return;
  sub.textContent = '正在识别空间结构…';
  sh.classList.add('rec');
  setTimeout(() => {
    sh.classList.remove('rec');
    openDetectResult();
  }, 1600);
}

function openDetectResult() {
  const detected = [
    { name:'冷藏室', char:'冷', conf:96, shelf:'sh_low',  type:'fridge',  note:'上层 / 中层 / 下层 / 果蔬抽屉 + 门 3 格' },
    { name:'冷冻室', char:'冻', conf:91, shelf:'sh_f2',   type:'freezer', note:'冷冻上层 / 冷冻下层 + 门 1 格' }
  ];
  const foods = [
    { name:'西红柿', char:'柿', cat:'veg',   conf:94, shelf:'sh_low'  },
    { name:'鸡蛋',   char:'蛋', cat:'meat',  conf:89, shelf:'sh_mid'  },
    { name:'牛奶',   char:'奶', cat:'dairy', conf:86, shelf:'dsh_c1' },
    { name:'大白菜', char:'菜', cat:'veg',   conf:78, shelf:'sh_draw' }
  ];

  openFull(`
    <div class="scan" style="background:var(--bg)">
      <div style="flex:none;padding:16px 20px 10px;background:var(--bg)">
        <div style="display:flex;align-items:center;justify-content:space-between">
          <div class="sheet-title">识别结果</div>
          <button class="sheet-close" data-act="close">${I.x}</button>
        </div>
        <div style="font-size:11.5px;color:var(--muted);margin-top:4px">已识别 2 个空间 · ${foods.length} 件食材，确认后入库</div>
      </div>
      <div style="flex:1;overflow-y:auto;padding:4px 20px 20px">
        <div class="sec-head"><span class="sec-title">空间结构</span></div>
        <div class="detect-list">
          ${detected.map(d => `
            <div class="detect">
              <span class="chip-f" style="background:${d.type==='freezer'?'#3D7EA6':'#5B8C5A'}">${esc(d.char)}</span>
              <div style="flex:1">
                <div style="font-size:13.5px;font-weight:600">${esc(d.name)}</div>
                <div style="font-size:11px;color:var(--muted);margin-top:2px">${esc(d.note)}</div>
              </div>
              <span class="shelf-assign">${esc(shelfName(d.shelf))}</span>
              <span class="conf ${d.conf<90?'mid':''}">${d.conf}%</span>
            </div>`).join('')}
        </div>

        <div class="sec-head"><span class="sec-title">识别到的食材</span><span class="sec-more">全部勾选</span></div>
        <div class="detect-list" id="detectFoods">
          ${foods.map((f,i) => `
            <div class="detect" data-act="toggleDetect" data-id="${i}">
              <span class="row-check on">${I.check}</span>
              <span class="chip-f" style="background:${CAT[f.cat].color}">${esc(f.char)}</span>
              <div style="flex:1">
                <div style="font-size:13.5px;font-weight:600">${esc(f.name)}</div>
                <div style="font-size:11px;color:var(--muted);margin-top:2px">${esc(shelfName(f.shelf))}</div>
              </div>
              <span class="conf ${f.conf<85?'mid':''}">${f.conf}%</span>
            </div>`).join('')}
        </div>
        <div class="hint-card" style="margin-top:14px">
          ${I.sparkle}
          <div>真机上识别完成后可直接拖拽修正存放层位；未识别的区域可手动补充分层。</div>
        </div>
      </div>
      <div class="scan-bar" style="background:var(--bg);border-top:1px solid var(--line-2);padding:12px 20px 28px">
        <button class="btn ghost" data-act="close" style="flex:none">取消</button>
        <button class="btn" style="flex:1" data-act="confirmDetect">确认入库</button>
      </div>
    </div>`);
  window.__detectedFoods = foods;
  window.__detectSel = foods.map(() => true);
}

/* ---------- 手动建模 ---------- */
/** 第 1 项：温度编辑弹窗（整行可点的大热区由此进入） */
function openTempEdit(ci) {
  const c = state.fridge.compartments[ci];
  if (!c) return;
  const presets = c.type === 'freezer'
    ? ['-18°C', '-20°C ~ -16°C', '-22°C', '速冻 -24°C']
    : ['2~6°C', '0~4°C', '4~8°C', '保鲜 0~2°C'];
  openSheet(`
    <div class="sheet-grab"></div>
    <div class="sheet-head">
      <div>
        <div class="sheet-title">${esc(c.name)} · 温度设置</div>
        <div style="font-size:11.5px;color:var(--muted);margin-top:3px">可单选预设，或自定义输入</div>
      </div>
      <button class="sheet-close" data-act="close">${I.x}</button>
    </div>
    <div class="sheet-body">
      <div class="temp-presets">
        ${presets.map(p => `<button class="temp-preset ${c.temp === p ? 'on' : ''}" data-act="pickTemp" data-ci="${ci}" data-v="${esc(p)}">${esc(p)}</button>`).join('')}
      </div>
      <div class="field" style="margin-top:14px">
        <label>自定义温度文案</label>
        <input class="input" id="tempCustom" value="${esc(c.temp)}" placeholder="如 3~5°C">
      </div>
      <div class="hint-card" style="margin-top:12px">
        ${I.clock}
        <div>温度仅用于记录与提醒参考，不影响推荐算法。修改后会同步显示在冰箱分区标题上。</div>
      </div>
    </div>
    <div class="sheet-foot">
      <button class="btn block" data-act="saveTemp" data-ci="${ci}">保存温度</button>
    </div>`);
}

/**
 * 就地刷新建模弹窗：保留滚动位置与未提交的冰箱名输入（第 2 项根因修复）。
 * 旧的 openManualModel() 每次增删门都整体重建 DOM，滚动跳回顶部、输入丢失，
 * 用户误以为操作没生效而反复点击，导致门/门格数量虚增。
 */
function refreshManualModel() {
  const body = $('#overlay .sheet-body');
  const scrollTop = body ? body.scrollTop : 0;
  const nameInput = $('#fridgeName');
  const draftName = nameInput ? nameInput.value : null;
  openManualModel();
  const body2 = $('#overlay .sheet-body');
  if (body2) { body2.scrollTop = scrollTop; requestAnimationFrame(() => { body2.scrollTop = scrollTop; }); }
  const nameInput2 = $('#fridgeName');
  if (nameInput2 && draftName !== null) nameInput2.value = draftName;
}

/**
 * 第十轮第 4 项：选样式后给出「全打开」线条示意图。
 * 左侧画柜内层，右侧画门储物格，和冰箱页的实际结构一一对应。
 */
function styleDiagramHTML(style) {
  const plan = style === 'custom' ? state.fridge.compartments : styleCompPlan(style);
  const comps = (plan && plan.length) ? plan : state.fridge.compartments;
  if (!comps.length) return `<div class="diagram-empty">还没有分区，先添加一个冰箱吧</div>`;
  const compsHTML = comps.map(c => {
    const type = compTypeOf(c.type);
    const shelves = c.shelves || [];
    const doors = (c.doors || []).filter(d => (d.shelves || []).length);
    const bins = doors.flatMap(d => d.shelves.map(sh => ({ sh, name: d.name })));
    const shelfRows = shelves.map((sh, i) => `
      <div class="sd-row"><span class="sd-no">${i + 1}</span><span>${esc(sh.name)}</span>${sh.note ? `<small>${esc(sh.note)}</small>` : ''}</div>`).join('')
      || `<div class="sd-row empty">无柜内层</div>`;
    const binRows = bins.map((b, i) => `
      <div class="sd-row door"><span class="sd-no sm">${i + 1}</span><span>${esc(b.sh.name)}</span><small>${esc(b.name)}</small></div>`).join('')
      || `<div class="sd-row empty">无门格</div>`;
    return `<div class="sd-comp" style="--sd-color:${type.color}">
      <div class="sd-head"><b>${esc(c.name)}</b><span>${esc(c.temp)}</span><i>${type.label}</i></div>
      <div class="sd-cols">
        <div class="sd-col">
          <div class="sd-col-title">柜内层 · ${shelves.length}</div>
          ${shelfRows}
        </div>
        <div class="sd-col is-door">
          <div class="sd-col-title">门储物格 · ${bins.length}</div>
          ${binRows}
        </div>
      </div>
    </div>`;
  }).join('');
  return `<div class="style-diagram">
    <div class="sd-list">${compsHTML}</div>
    <div class="diagram-cap">${style === 'custom'
      ? '自定义：沿用当前分区，可继续增删'
      : '全打开示意 · 左：柜内层　右：门储物格'}</div>
  </div>`;
}

/** 第十轮第 2 项：真正保存时才询问是否清空食材 */
function askStyleSwitch(style) {
  openSheet(`
    <div class="sheet-grab"></div>
    <div class="sheet-head">
      <div>
        <div class="sheet-title">切换冰箱样式？</div>
        <div style="font-size:11.5px;color:var(--muted);margin-top:3px">保存前确认，避免误删食材</div>
      </div>
      <button class="sheet-close" data-act="close">${I.x}</button>
    </div>
    <div class="sheet-body">
      <div class="confirm-box">
        <div class="confirm-item">将按「<b>${esc(styleLabel(style))}</b>」重建分区，当前 <b>${state.items.length} 件食材</b>会被清空（分区结构不同，无法安全映射）。确认继续吗？</div>
      </div>
    </div>
    <div class="sheet-foot">
      <div class="field-row">
        <button class="btn ghost" data-act="backToModel">返回建模</button>
        <button class="btn danger" data-act="confirmStyleSwitch" data-v="${esc(style)}">确认清空并保存</button>
      </div>
    </div>`);
}

/** 应用暂存的样式：这是唯一会清空食材的路径 */
function applyPendingStyle(style) {
  state.fridge.style = style;
  const plan = styleCompPlan(style);
  if (plan) {
    state.fridge.compartments = plan;
    state.items = [];
    ui.openComp = null; ui.collapsed.clear(); ui.doorPage = null; ui.focusComp = null;
  }
  pendingStyle = null;
  track('model', `切换冰箱样式：${styleLabel(style)}`);
  closeSheet(); render();
  toast(plan ? `已切换：${styleLabel(style)} · 食材已清空，请重新录入` : `已切换：${styleLabel(style)}`);
}

function openManualModel() {
  const f = state.fridge;
  const activeStyle = pendingStyle || f.style || 'double';
  openSheet(`
    <div class="sheet-grab"></div>
    <div class="sheet-head">
      <div>
        <div class="sheet-title">手动创建冰箱空间</div>
        <div style="font-size:11.5px;color:var(--muted);margin-top:3px">自定义冷藏/冷冻分区与层数</div>
      </div>
      <button class="sheet-close" data-act="close">${I.x}</button>
    </div>
    <div class="sheet-body">
      <div class="field">
        <label>冰箱名称</label>
        <input class="input" id="fridgeName" value="${esc(f.name)}">
      </div>
      <!-- 第 6 项：冰箱样式（单开/对开/双开/四门），以人为基准 -->
      <div class="field">
        <label>冰箱样式（开门方式）</label>
        <div class="style-picker">
          ${(typeof FRIDGE_STYLES !== 'undefined' ? FRIDGE_STYLES : []).map(s => `
            <button class="style-opt ${activeStyle === s.k ? 'on' : ''}" data-act="setFridgeStyle" data-v="${s.k}">
              ${styleIconSVG(s.k)}
              <b>${s.label}</b>
              <i>${s.doors}</i>
            </button>`).join('')}
          <button class="style-opt custom ${activeStyle === 'custom' ? 'on' : ''}" data-act="setFridgeStyle" data-v="custom">
            ${styleIconSVG('custom')}<b>自定义</b><i>沿用当前分区</i>
          </button>
        </div>
        ${styleDiagramHTML(activeStyle)}
        <div class="field-hint">${pendingStyle && pendingStyle !== f.style
          ? `已选择「${esc(styleLabel(activeStyle))}」，<b>尚未保存</b>；点底部保存后才会重建分区，食材会在确认后才清空。`
          : '点样式查看全打开示意图；仅点选不会改动冰箱结构，保存时才生效。'}</div>
      </div>
      <div class="sec-head"><span class="sec-title">分区与分层</span></div>
      <!-- 第 3/4 项：按类型新增分区，可指定变温/软冻/零度保鲜/果蔬室 -->
      <div class="comp-add-types" id="compAddTypes">
        ${(typeof COMPARTMENT_TYPES !== 'undefined' ? COMPARTMENT_TYPES : []).map(tp => `
          <button class="cat-add" data-act="addCompTyped" data-v="${tp.k}">
            <span class="dot" style="background:${tp.color}"></span>${tp.label}<small>${tp.temp}</small>
          </button>`).join('')}
      </div>
      <div id="compEditor">
        ${f.compartments.length ? f.compartments.map((c, ci) => `
          <div class="card" style="padding:12px;margin-bottom:9px">
            <div style="display:flex;align-items:center;gap:6px;margin-bottom:9px">
              <span class="chip-f sm" style="background:${compTypeOf(c.type).color}">${esc(c.name[0])}</span>
              <input class="input" style="padding:6px 9px;font-size:13px;font-weight:600;flex:1;min-width:0" value="${esc(c.name)}" data-act="renameComp" data-ci="${ci}" data-field="name">
              <select class="input" style="padding:6px 6px;font-size:11.5px;max-width:92px" data-act="renameComp" data-ci="${ci}" data-field="type">
                ${(typeof COMPARTMENT_TYPES !== 'undefined' ? COMPARTMENT_TYPES : []).map(tp => `
                  <option value="${tp.k}" ${c.type===tp.k?'selected':''}>${tp.label}</option>`).join('')}
              </select>
              <button class="mv-btn" data-act="moveComp" data-ci="${ci}" data-dir="up" ${ci===0?'disabled':''} title="上移">${I.up}</button>
              <button class="mv-btn" data-act="moveComp" data-ci="${ci}" data-dir="down" ${ci===f.compartments.length-1?'disabled':''} title="下移">${I.down}</button>
              <button class="sheet-close" data-act="delComp" data-ci="${ci}">${I.trash}</button>
            </div>
            ${c.shelves.map((sh, si) => `
              <div style="display:flex;align-items:center;gap:8px;margin-bottom:6px">
                <span style="font-size:11px;color:var(--muted);width:34px;flex:none">第${si+1}层</span>
                <input class="input" style="padding:6px 9px;font-size:12.5px" value="${esc(sh.name)}" data-act="renameShelf" data-ci="${ci}" data-si="${si}" data-field="name">
                <input class="input" style="padding:6px 9px;font-size:11.5px;max-width:104px" value="${esc(sh.note||'')}" placeholder="备注" data-act="renameShelf" data-ci="${ci}" data-si="${si}" data-field="note">
                <button class="sheet-close" data-act="delShelf" data-ci="${ci}" data-si="${si}">${I.x}</button>
              </div>`).join('')}
            <button class="btn ghost sm" style="width:100%;margin-top:4px" data-act="addShelf" data-ci="${ci}">${I.plus} 增加一层</button>

            <!-- 门储物格 -->
            <div class="door-edit">
              <div class="de-head">
                <span>${I.door} 门储物格</span>
                <button class="sec-more" data-act="addDoor" data-ci="${ci}">＋ 增加门</button>
              </div>
              ${(c.doors||[]).map((d, di) => `
                <div class="de-door">
                  <div style="display:flex;align-items:center;gap:6px;margin-bottom:6px">
                    <input class="input" style="padding:5px 8px;font-size:12px;font-weight:600" value="${esc(d.name)}" data-act="renameDoor" data-ci="${ci}" data-di="${di}" data-field="name">
                    <button class="sheet-close" data-act="delDoor" data-ci="${ci}" data-di="${di}" title="删除此门">${I.trash}</button>
                  </div>
                  <!-- 第 6 项：以人为基准设置左右门与开门方向 -->
                  <div class="door-orient">
                    <div class="seg-mini">
                      ${(typeof DOOR_SIDES !== 'undefined' ? DOOR_SIDES : []).map(s => `
                        <button class="${(d.side || 'single') === s.k ? 'on' : ''}" data-act="setDoorSide" data-ci="${ci}" data-di="${di}" data-v="${s.k}">${s.label}</button>`).join('')}
                    </div>
                    <div class="seg-mini">
                      ${(typeof HINGE_DIRS !== 'undefined' ? HINGE_DIRS : []).map(h => `
                        <button class="${(d.hinge || 'left') === h.k ? 'on' : ''}" data-act="setDoorHinge" data-ci="${ci}" data-di="${di}" data-v="${h.k}">${h.label}</button>`).join('')}
                    </div>
                  </div>
                  ${(d.shelves||[]).map((sh, si) => `
                    <div style="display:flex;align-items:center;gap:6px;margin-bottom:5px;padding-left:8px">
                      <input class="input door-shelf-name" style="padding:5px 8px;font-size:11.5px" value="${esc(sh.name)}" placeholder="格名" data-act="renameDoorShelf" data-ci="${ci}" data-di="${di}" data-si="${si}" data-field="name">
                      <input class="input" style="padding:5px 8px;font-size:11.5px" value="${esc(sh.note||'')}" placeholder="备注" data-act="renameDoorShelf" data-ci="${ci}" data-di="${di}" data-si="${si}" data-field="note">
                      <button class="sheet-close" data-act="delDoorShelf" data-ci="${ci}" data-di="${di}" data-si="${si}">${I.x}</button>
                    </div>`).join('')}
                  <button class="btn ghost sm" style="width:100%;margin-top:2px" data-act="addDoorShelf" data-ci="${ci}" data-di="${di}">${I.plus} 增加门格</button>
                </div>`).join('') || '<div class="de-empty">暂无门储物格。冷藏室门上通常有 2-3 个格子。</div>'}
            </div>
          </div>`).join('') : `
        <div class="fridge-empty">
          ${I.fridge}
          <div class="fe-title">冰箱里还没有分区</div>
          <div class="fe-sub">把不想要的分区都删掉后会来到这里，可以随时重新添加。</div>
          <button class="btn block accent" data-act="addNewFridge">${I.plus} 添加一个新的冰箱吧</button>
        </div>`}
      </div>
      <div class="hint-card" style="margin-top:12px">
        ${I.layers}
        <div>删除分层时，该层内食材会一并移除；改名不影响已有食材的归属。</div>
      </div>
      <div class="hint-card" style="margin-top:8px;background:#F3F1FA;border-color:#DCD6EE;color:#5A4B78">
        ${I.door}
        <div>冷藏室门上通常还有 2-3 个储物格（放饮料、酱料、鸡蛋），冷冻门也有独立格位。这里可以单独建门与门格，食材也能直接拖进门格。</div>
      </div>
    </div>
    <div class="sheet-foot">
      <button class="btn block" data-act="saveFridge">保存冰箱结构</button>
    </div>`);
}

/* ---------- 添加厨具/调料/常备 ---------- */
function openAddKit() {
  const kinds = [
    { k:'cookware',  label:'厨具',   lib:TOOL_LIBRARY,    color:'#3D7EA6' },
    { k:'seasoning', label:'调味品', lib:SEASONING_LIBRARY, color:'#8A6BA8' },
    { k:'staple',    label:'常备食材', lib:['大米','面粉','挂面','食用油','白糖','淀粉','红豆','燕麦片','糯米','面条','玉米油','橄榄油'], color:'#A8894E' }
  ];
  openSheet(`
    <div class="sheet-grab"></div>
    <div class="sheet-head">
      <div>
        <div class="sheet-title">添加厨房物品</div>
        <div style="font-size:11.5px;color:var(--muted);margin-top:3px">选择分类 → 选择或自定义</div>
      </div>
      <button class="sheet-close" data-act="close">${I.x}</button>
    </div>
    <div class="sheet-body">
      <div class="segmented" id="kitKindSeg">
        ${kinds.map((k,i) => `<button class="${i===0?'on':''}" data-act="kitKind" data-id="${k.k}">${k.label}</button>`).join('')}
      </div>
      <div class="field">
        <label>常见物品</label>
        <div class="pill-row" id="kitLib"></div>
      </div>
      <div class="field">
        <label>自定义新增</label>
        <div class="field-row">
          <input class="input" id="kitName" placeholder="名称">
          <input class="input" id="kitQty" placeholder="数量" style="max-width:88px">
        </div>
        <button class="btn block sm" style="margin-top:9px" data-act="addKitCustom">${I.plus} 添加</button>
      </div>
    </div>`);
  window.__kitKinds = kinds;
  renderKitLib(kinds[0].k);
}
function renderKitLib(kind) {
  const k = window.__kitKinds.find(x => x.k === kind);
  const lib = $('#kitLib');
  if (!lib) return;
  lib.innerHTML = k.lib.map(n => {
    const owned = state.kitchen[kind].some(x => x.name === n && x.on);
    return `<button class="fchip ${owned ? 'on' : ''}" data-act="pickKit" data-kind="${kind}" data-name="${esc(n)}" data-color="${k.color}">${esc(n)}${owned ? ' ✓' : ''}</button>`;
  }).join('');
}

/* ---------- 第八轮：通用二次确认弹窗 ---------- */
function openConfirm(opt) {
  openSheet(`
    <div class="sheet-grab"></div>
    <div class="sheet-head">
      <div>
        <div class="sheet-title">${esc(opt.title || '确认操作')}</div>
        <div style="font-size:11.5px;color:var(--muted);margin-top:3px">${esc(opt.subtitle || '此操作不可撤销')}</div>
      </div>
      <button class="sheet-close" data-act="close">${I.x}</button>
    </div>
    <div class="sheet-body">
      <div class="confirm-box">${opt.body || ''}</div>
    </div>
    <div class="sheet-foot">
      <div class="field-row">
        <button class="btn ghost" data-act="close">取消</button>
        <button class="btn danger" data-act="${esc(opt.act)}" ${Object.entries(opt.data || {}).map(([k,v])=>`data-${k}="${esc(v)}"`).join(' ')}>${esc(opt.confirmText || '确认删除')}</button>
      </div>
    </div>`);
}

/* ---------- 第八轮第 9/10 项：厨房物品编辑（数量/保质期/删除） ---------- */
function openKitEditor(kind, id) {
  const x = state.kitchen[kind].find(v => v.id === id);
  if (!x) return;
  const label = kind === 'cookware' ? '厨具' : kind === 'seasoning' ? '调味品' : '常备食材';
  const showExpiry = (kind === 'staple' || kind === 'seasoning');
  openSheet(`
    <div class="sheet-grab"></div>
    <div class="sheet-head">
      <div>
        <div class="sheet-title">${esc(x.name)}</div>
        <div style="font-size:11.5px;color:var(--muted);margin-top:3px">${label} · 点「放大」查看实物图</div>
      </div>
      <button class="sheet-close" data-act="close">${I.x}</button>
    </div>
    <div class="sheet-body">
      ${x.img ? `
      <div class="kit-photo-view">
        <span class="thumb zoomable" data-act="zoomImage" data-src="${x.img}"><img src="${x.img}" alt="${esc(x.name)}"></span>
        <button class="btn ghost sm" data-act="zoomImage" data-src="${x.img}">${I.zoom} 放大查看</button>
      </div>` : ''}
      <div class="field">
        <label>名称</label>
        <input class="input" id="keName" value="${esc(x.name)}">
      </div>
      <div class="field">
        <label>数量 / 规格</label>
        <input class="input" id="keQty" value="${esc(x.qty || '')}" placeholder="如 2 袋 / 5L / 1 台">
      </div>
      ${showExpiry ? `
      <div class="field">
        <label>保质期（天，留空表示不关心）</label>
        <input class="input" type="number" id="keExpiry" value="${x.remainingDays != null ? x.remainingDays : ''}" placeholder="如 30">
        <div class="field-hint">0 = 今天到期；负数表示已过期。厨房页会在临期时提示。</div>
      </div>` : ''}
      <div class="field-row" style="margin-top:6px">
        <button class="btn ghost sm" data-act="kitPhoto" data-kind="${kind}" data-id="${id}">${I.photo} 换真实图片</button>
      </div>
    </div>
    <div class="sheet-foot">
      <div class="field-row">
        <button class="btn ghost danger-text" data-act="askDelKit" data-kind="${kind}" data-id="${id}">${I.trash} 删除</button>
        <button class="btn" data-act="saveKitEditor" data-kind="${kind}" data-id="${id}">保存修改</button>
      </div>
    </div>`);
}

/* ---------- 第八轮第 11 项：图片放大查看 ---------- */
function openImageZoom(src) {
  if (!src) return;
  openFull(`
    <div class="img-zoom" data-act="closeZoom">
      <button class="img-zoom-close" data-act="closeZoom">${I.x}</button>
      <img src="${src}" alt="放大查看">
      <div class="img-zoom-tip">点击任意处关闭</div>
    </div>`);
}

/* ---------- 周期参数配置 ---------- */
function openCycleConfig() {
  const cp = cycleParams();
  openSheet(`
    <div class="sheet-grab"></div>
    <div class="sheet-head">
      <div>
        <div class="sheet-title">盘点周期设置</div>
        <div style="font-size:11.5px;color:var(--muted);margin-top:3px">周期 = f(家庭人数, 做饭频率)</div>
      </div>
      <button class="sheet-close" data-act="close">${I.x}</button>
    </div>
    <div class="sheet-body">
      <div class="field">
        <label>家庭人数</label>
        <div class="size-picker">
          ${[1,2,3,4,5,6].map(n => `
            <button class="${cp.size===n?'on':''}" data-act="setSize" data-v="${n}">${n}</button>`).join('')}
        </div>
        <div style="font-size:11px;color:var(--muted);margin-top:7px">
          人越多消耗越快，盘点周期相应缩短（当前系数 ${HOUSEHOLD_FACTOR[cp.size-1].toFixed(2)}）
        </div>
      </div>

      <div class="field">
        <label>做饭频率</label>
        <div class="freq-list">
          ${COOK_FREQ.map(f => `
            <button class="freq-opt ${cp.freqKey===f.k?'on':''}" data-act="setFreq" data-v="${f.k}">
              <span class="fo-name">${esc(f.label)}</span>
              <span class="fo-sub">${esc(f.perWeek)}</span>
              <span class="fo-cycle">×${f.factor.toFixed(2)}</span>
            </button>`).join('')}
        </div>
      </div>

      <div class="cycle-preview">
        <div class="cp-title">推算结果</div>
        ${INVENTORY_KINDS.map(k => {
          const days = computeCycleDays(k.k, cp.size, cp.freqKey);
          const r = reminderOf(k.k);
          return `<div class="cp-row">
            <span>${esc(k.label)}</span>
            <b>每 ${days} 天</b>
            <i class="${r.daysLeft<=0?'over':''}">${daysText(r.daysLeft)}</i>
          </div>`;
        }).join('')}
      </div>

      <div class="hint-card" style="margin-top:14px">
        ${I.flame}
        <div>公式：<b>基准 7 天 × 人数系数 × 频率系数</b>。基准对应「1 人 / 每周 3 次」；
        冰箱食材消耗最快故周期最短，厨具几乎不变故周期最长（上限 180 天）。</div>
      </div>
    </div>
    <div class="sheet-foot">
      <button class="btn block" data-act="close">完成</button>
    </div>`);
}

/* ---------- 厨具图片：替换 / 移除 ---------- */
function openKitPhoto(kind, id) {
  const x = state.kitchen[kind].find(i => i.id === id);
  if (!x) return;

  openSheet(`
    <div class="sheet-grab"></div>
    <div class="sheet-head">
      <div>
        <div class="sheet-title">${esc(x.name)}</div>
        <div style="font-size:11.5px;color:var(--muted);margin-top:3px">用真实图片替换默认图标</div>
      </div>
      <button class="sheet-close" data-act="close">${I.x}</button>
    </div>
    <div class="sheet-body">
      <div class="photo-preview">
        ${x.img
          ? `<span class="zoomable" data-act="zoomImage" data-src="${x.img}" title="点图放大"><img src="${x.img}" alt="${esc(x.name)}"></span>`
          : `<div class="photo-empty">${I.image}<span>暂无图片</span></div>`}
      </div>

      <div class="field" style="margin-top:16px">
        <label>图片来源</label>
        <div class="photo-actions">
          <button class="btn ghost" data-act="kitPhotoPick" data-kind="${kind}" data-id="${id}" data-src="camera">${I.camera} 拍照</button>
          <button class="btn ghost" data-act="kitPhotoPick" data-kind="${kind}" data-id="${id}" data-src="album">${I.image} 相册</button>
        </div>
        <div style="font-size:11px;color:var(--muted);margin-top:8px;line-height:1.55">
          真机上「拍照」调用 <code>UIImagePickerController</code>（相机），「相册」调用 <code>PhotosPicker</code>；
          图片经压缩至长边 320px 的 JPEG 后写入本机缓存，不上传、不同步。
        </div>
      </div>

      ${x.img ? `
      <div class="field">
        <label>已上传图片</label>
        <div style="font-size:11.5px;color:var(--muted);line-height:1.6">
          上传时间 ${esc(x.imgAt ? fmtDate(x.imgAt) + ' ' + fmtRel(x.imgAt) : '未知')}<br>
          大小约 ${Math.round((x.img || '').length * 0.75 / 1024)} KB（已压缩）
        </div>
      </div>` : ''}
    </div>
    <div class="sheet-foot">
      <div class="field-row">
        ${x.img ? `<button class="btn ghost" data-act="kitPhotoRemove" data-kind="${kind}" data-id="${id}">${I.trash} 移除图片</button>` : '<span></span>'}
        <button class="btn" data-act="close">完成</button>
      </div>
    </div>`);
}

/* ---------- 自定义菜谱 ----------
   window.__rp 为唯一数据源，任何增删改后整体重绘，避免编辑态丢失 */
function openAddRecipe(editId) {
  const r = editId ? allRecipes().find(x => x.id === editId) : null;
  window.__rp = {
    id: r ? r.id : null,
    editId: editId || null,
    name: r ? r.name : '',
    cat:  r ? r.cat  : 'dish',
    time: r ? r.time : 20,
    diff: r ? r.diff : '简单',
    need:  r ? r.need.slice()  : [],
    tools: r ? r.tools.slice() : [],
    steps: r ? r.steps.slice() : []
  };
  renderRecipeSheet();
}

/* 重绘前把当前表单值收回数据源，防止输入丢失 */
function syncRecipeForm() {
  const rp = window.__rp;
  if (!rp) return;
  if ($('#rpName'))  rp.name = $('#rpName').value;
  if ($('#rpCat'))   rp.cat  = $('#rpCat').value;
  if ($('#rpTime'))  rp.time = Number($('#rpTime').value) || 20;
  if ($('#rpDiff'))  rp.diff = $('#rpDiff').value;
  $$('#rpSteps textarea').forEach((el, i) => { if (rp.steps[i] !== undefined) rp.steps[i] = el.value; });
}

function renderRecipeSheet() {
  const rp = window.__rp;
  const r = rp.editId ? allRecipes().find(x => x.id === rp.editId) : null;
  const need = rp.need, tools = rp.tools, steps = rp.steps;

  openSheet(`    <div class="sheet-grab"></div>
    <div class="sheet-head">
      <div>
        <div class="sheet-title">${r ? '编辑菜谱' : '新增我的菜谱'}</div>
        <div style="font-size:11.5px;color:var(--muted);margin-top:3px">自定义成品与制作方式</div>
      </div>
      <button class="sheet-close" data-act="close">${I.x}</button>
    </div>
    <div class="sheet-body">
      <div class="field-row">
        <div class="field">
          <label>菜品名称</label>
          <input class="input" id="rpName" value="${esc(rp.name)}" placeholder="如：外婆的番茄面">
        </div>
        <div class="field" style="max-width:104px">
          <label>分类</label>
          <select class="input" id="rpCat">
            <option value="dish" ${rp.cat==='dish'?'selected':''}>菜品</option>
            <option value="soup" ${rp.cat==='soup'?'selected':''}>汤品</option>
            <option value="dessert" ${rp.cat==='dessert'?'selected':''}>甜品</option>
          </select>
        </div>
      </div>
      <div class="field-row">
        <div class="field">
          <label>耗时（分钟）</label>
          <input class="input" type="number" id="rpTime" value="${rp.time}">
        </div>
        <div class="field">
          <label>难度</label>
          <select class="input" id="rpDiff">
            ${['简单','中等','较难'].map(d=>`<option ${rp.diff===d?'selected':''}>${d}</option>`).join('')}
          </select>
        </div>
      </div>

      <div class="field">
        <label>所需食材（点击下方选择）</label>
        <div class="chip-input" id="rpNeed">
          ${need.map(n=>`<span class="ci-tag"><span class="chip-f sm" style="background:#8A8177;width:18px;height:18px;font-size:9px;border-radius:5px">${esc(n[0])}</span>${esc(n)}<button data-act="rmNeed" data-name="${esc(n)}">${I.x}</button></span>`).join('')}
          <input id="rpNeedInput" placeholder="输入后回车添加">
        </div>
      </div>
      <div class="field">
        <label>常用食材快选</label>
        <div class="pill-row">
          ${FOOD_LIBRARY.slice(0,16).map(f=>`<button class="fchip" data-act="addNeed" data-name="${esc(f.name)}">${esc(f.name)}</button>`).join('')}
        </div>
      </div>

      <div class="field">
        <label>所需厨具</label>
        <div class="pill-row" id="rpTools">
          ${tools.map(n=>`<span class="ci-tag" style="background:#E7EDF3;color:#41627A">${esc(n)}<button data-act="rmTool" data-name="${esc(n)}">${I.x}</button></span>`).join('')}
          ${state.kitchen.cookware.filter(c=>c.on).map(c=>`<button class="fchip" data-act="addTool" data-name="${esc(c.name)}">${esc(c.name)}</button>`).join('')}
        </div>
      </div>

      <div class="field">
        <label>制作步骤</label>
        <div id="rpSteps">
          ${steps.map((s,i)=>`
            <div class="step-editor">
              <div class="se-head"><span class="se-num">${i+1}</span><b>步骤 ${i+1}</b>
                <button class="sheet-close" data-act="rmStep" data-i="${i}">${I.x}</button></div>
              <textarea class="input" data-step="${i}" style="min-height:56px">${esc(s)}</textarea>
            </div>`).join('')}
        </div>
        <button class="btn ghost sm" style="width:100%;margin-top:4px" data-act="addStep">${I.plus} 增加步骤</button>
      </div>
    </div>
    <div class="sheet-foot">
      <button class="btn block" data-act="saveRecipe" data-id="${rp.editId||''}">${r ? '保存修改' : '保存菜谱'}</button>
    </div>`);
}

/* ---------- 菜谱详情：内置菜谱的四段式展示 ---------- */
const HEAT_LABEL = { high:'大火', medium:'中火', 'medium-low':'中小火', low:'小火', off:'关火' };

function renderRecipeDetailSections(d, fallbackSteps) {
  const parts = [];

  // 简介
  if (d.description) {
    parts.push(`<div class="recipe-intro">${esc(d.description)}</div>`);
  }

  // ② 材料处理过程
  if (d.prep && d.prep.length) {
    parts.push(`<div class="dh-sec">
      <h3>材料处理 <span class="n">${d.prep.length} 步</span></h3>
      <div class="step-list">
        ${d.prep.slice().sort((a,b)=>a.order-b.order).map((p,i)=>`
          <div class="step-item prep"><span class="sn">${i+1}</span><div class="st">${esc(p.text)}
            ${p.duration ? `<span class="step-tag">${esc(p.duration)}</span>` : ''}</div></div>`).join('')}
      </div>
    </div>`);
  }

  // ③ 配比过程
  if (d.ratios && d.ratios.length) {
    parts.push(`<div class="dh-sec">
      <h3>调味配比 <span class="n">${d.ratios.length} 组</span></h3>
      <div class="ratio-list">
        ${d.ratios.map(ra=>`
          <div class="ratio-card">
            <div class="ratio-name">${esc(ra.name)}</div>
            <div class="ratio-parts">${ra.parts.map(p=>`<span class="ratio-part">${esc(p)}</span>`).join('')}</div>
          </div>`).join('')}
      </div>
    </div>`);
  }

  // ④ 烹饪要求
  const cookList = (d.cooking && d.cooking.length) ? d.cooking : [];
  if (cookList.length) {
    parts.push(`<div class="dh-sec">
      <h3>烹饪步骤 <span class="n">${cookList.length} 步</span></h3>
      <div class="step-list">
        ${cookList.slice().sort((a,b)=>a.order-b.order).map((c,i)=>`
          <div class="step-item"><span class="sn">${i+1}</span><div class="st">${esc(c.text)}
            <span class="step-tags">
              ${c.heat ? `<span class="step-tag heat">${HEAT_LABEL[c.heat]||esc(c.heat)}</span>` : ''}
              ${c.duration ? `<span class="step-tag">${esc(c.duration)}</span>` : ''}
              ${c.cue ? `<span class="step-tag cue">${esc(c.cue)}</span>` : ''}
            </span>
          </div></div>`).join('')}
      </div>
    </div>`);
  } else if (fallbackSteps && fallbackSteps.length) {
    parts.push(`<div class="dh-sec">
      <h3>制作步骤 <span class="n">${fallbackSteps.length} 步</span></h3>
      <div class="step-list">
        ${fallbackSteps.map((st,i)=>`
          <div class="step-item"><span class="sn">${i+1}</span><div class="st">${esc(st)}</div></div>`).join('')}
      </div>
    </div>`);
  }

  // 注意事项
  if (d.notes && d.notes.length) {
    parts.push(`<div class="dh-sec">
      <h3>关键提示</h3>
      <div class="recipe-notes">${d.notes.map(n=>`<div>· ${esc(n)}</div>`).join('')}</div>
    </div>`);
  }

  // 数据来源与复核提示
  parts.push(`<div class="recipe-source">
    <div>菜谱来源：<a href="${esc(d.sourceUrl)}" target="_blank" rel="noopener">HowToCook（Unlicense 公有领域）</a></div>
    ${d.needsReview ? '<div class="review-hint">部分用量以原文表达为准，建议核对来源后再下锅。</div>' : ''}
  </div>`);

  return parts.join('');
}

/* ---------- 菜谱详情 ---------- */
function openRecipeDetail(id) {
  const r = allRecipes().find(x => x.id === id);
  if (!r) return;
  const s = scoreRecipe(r, pantryNames(), toolNames());
  const c = RECIPE_CAT[r.cat];
  const stCls = s.ready ? 'ok' : s.status === 'mid' ? 'mid' : 'low';

  openSheet(`
    <div class="sheet-grab"></div>
    <div class="sheet-head">
      <div>
        <div class="sheet-title">${esc(r.name)}</div>
        <div style="font-size:11.5px;color:var(--muted);margin-top:3px">${c.name} · ${r.time} 分钟 · ${esc(r.diff)}</div>
      </div>
      <button class="sheet-close" data-act="close">${I.x}</button>
    </div>
    <div class="sheet-body">
      <div class="detail-hero" style="background:linear-gradient(135deg, ${c.color}, ${c.color}CC)">
        <div class="dh-icon">${esc(r.char)}</div>
        <div class="dh-title">${esc(r.name)}</div>
        <div class="dh-meta">
          <span>${I.clock} ${r.time} 分钟</span>
          <span>${I.chef} ${esc(r.diff)}</span>
          <span>匹配度 ${s.pct}%</span>
        </div>
      </div>

      ${s.missing.length ? `
        <div class="net-banner offline" style="margin-bottom:14px">
          ${I.wifioff}
          <div>还缺 ${s.lackCount} 样${s.missing.map(m=>m.n).join('、')}。${s.missing.filter(m=>m.sub).map(m=>m.sub).length ? '可考虑替代：' + s.missing.filter(m=>m.sub).map(m=>m.sub).join('、') : ''}</div>
        </div>` : `
        <div class="net-banner online" style="margin-bottom:14px">${I.check}<div>食材与厨具齐全，现在就可以开做</div></div>`}

      <div class="dh-sec">
        <h3>所需食材 <span class="n">${s.have.length}/${r.need.length} 已有</span></h3>
        <div class="card" style="padding:4px 13px">
          ${r.need.map(n=>{
            const has = pantryNames().has(n);
            const lib = FOOD_LIBRARY.find(f=>f.name===n);
            const color = has ? (lib?CAT[lib.cat].color:'#8A8177') : '#C9C2B8';
            const d = r.detail;
            const ing = d ? (d.ingredients.find(i=>i.name===n) || d.optionalIngredients.find(i=>i.name===n)) : null;
            const qty = ing && ing.quantity ? ` ${esc(ing.quantity)}${esc(ing.unit||'')}` : '';
            return `<div class="ing-row">
              <span class="chip-f sm" style="background:${color}">${esc(n[0])}</span>
              <span class="ing-name" style="${has?'':'color:var(--muted)'}">${esc(n)}${qty}</span>
              ${has ? '<span class="row-tag ok">已有</span>' : '<span class="row-tag bad">缺少</span>'}
            </div>`;
          }).join('')}
        </div>
      </div>

      ${r.tools && r.tools.length ? `
      <div class="dh-sec">
        <h3>所需厨具 <span class="n">${s.tHave.length}/${r.tools.length} 已有</span></h3>
        <div class="card" style="padding:4px 13px">
          ${r.tools.map(t=>{
            const has = toolNames().has(t);
            return `<div class="ing-row">
              <span class="chip-f sm" style="background:${has?'#3D7EA6':'#C9C2B8'}">${esc(t[0])}</span>
              <span class="ing-name" style="${has?'':'color:var(--muted)'}">${esc(t)}</span>
              ${has ? '<span class="row-tag ok">已有</span>' : '<span class="row-tag bad">缺少</span>'}
            </div>`;
          }).join('')}
        </div>
      </div>` : ''}

      ${r.detail ? renderRecipeDetailSections(r.detail, r.steps) : `
      <div class="dh-sec">
        <h3>制作步骤 <span class="n">${r.steps.length} 步</span></h3>
        <div class="step-list">
          ${r.steps.map((st,i)=>`
            <div class="step-item"><span class="sn">${i+1}</span><div class="st">${esc(st)}</div></div>`).join('')}
        </div>
      </div>`}
    </div>
    <div class="sheet-foot">
      <div class="field-row">
        ${r.custom ? `<button class="btn ghost" data-act="editRecipe" data-id="${r.id}">${I.edit} 编辑</button>` : ''}
        <button class="btn" data-act="startCooking" data-id="${r.id}">${I.chef} 开始做菜</button>
      </div>
    </div>`);
}

/* ============================================================
   事件绑定
   ============================================================ */
function bindEvents() {
  /* Tab / 导航 */
  document.addEventListener('click', e => {
    const t = e.target.closest('[data-act]');
    if (!t) return;
    const act = t.dataset.act;

    switch (act) {
      case 'tab':        if (t.dataset.id !== 'fridge') ui.doorPage = null;
                         if (t.dataset.id !== 'discover') ui.recQuery = '';
                         state.tab = t.dataset.id; render(); break;
      case 'close':      closeSheet(); break;
      case 'recTab':     state.recTab = t.dataset.id; render(); break;
      case 'kitTab':     state.kitTab = t.dataset.id; render(); break;
      case 'goDiscover': state.tab = 'discover'; render(); break;
      case 'goFridge':   state.tab = 'fridge'; render(); break;
      case 'myRecipes':  state.tab = 'discover'; state.recTab = 'all'; render();
                         toast('在发现页点击右上角 ＋ 可新增自定义菜谱'); break;
      case 'clearRecipeSearch': {
        ui.recQuery = '';
        render();
        const el = $('#recipeSearch');
        if (el) { el.focus(); }
        break;
      }

      /* 冰箱 */
      case 'model':      openModelChoice(); break;
      case 'camera':     openCamera(); break;
      case 'openCamera': openCamera(); break;
      case 'openManual': openManualModel(); break;
      case 'doScan':     doScan(); break;
      case 'itemMenu':   openItemMenu(t.dataset.id); break;
      case 'addToShelf': openAddItem(t.dataset.id); break;
      /* 第九轮第 1 项：一次只打开一层，点外观门/展开按钮都只开一个间室 */
      case 'openFridge': {
        const list = state.fridge.compartments;
        const ci = t.dataset.ci != null ? Number(t.dataset.ci) : 0;
        const c = list[ci];
        if (!c) break;
        ui.openComp = (ui.openComp === c.id && t.dataset.ci != null) ? null : c.id;
        ui.collapsed.clear();
        ui.focusComp = ci;
        render();
        if (ui.openComp) {
          const el = $('.compartment');
          if (el) el.scrollIntoView({ behavior:'smooth', block:'start' });
        }
        break;
      }
      case 'closeComp': ui.openComp = null; ui.collapsed.clear(); render(); break;
      /* 第九轮第 1 项：单个层板单独收起 */
      case 'foldShelf': {
        const id = t.dataset.id;
        if (ui.collapsed.has(id)) ui.collapsed.delete(id); else ui.collapsed.add(id);
        render();
        break;
      }
      /* 第九轮第 2 项：门格二级页，返回主视图 */
      case 'openDoorPage': {
        ui.doorPage = { compId: Number(t.dataset.ci), doorId: Number(t.dataset.di) };
        render();
        $('#content').scrollIntoView({ behavior:'smooth', block:'start' });
        break;
      }
      /* 第十轮第 3 项：从外观上直接点某一格，只显示这一格 */
      case 'openBinPage': {
        ui.doorPage = {
          compId: Number(t.dataset.ci), doorId: Number(t.dataset.di), si: Number(t.dataset.si)
        };
        render();
        const focus = $('.door-page .door-shelf.focus');
        if (focus) focus.scrollIntoView({ behavior:'smooth', block:'center' });
        else $('#content').scrollIntoView({ behavior:'smooth', block:'start' });
        break;
      }
      case 'backFromDoor': ui.doorPage = null; render(); break;
      /* 第 11 项：图片放大 */
      case 'zoomImage':  e.stopPropagation(); openImageZoom(t.dataset.src); break;
      case 'closeZoom':  closeSheet(); break;

      case 'saveItem': {
        const it = state.items.find(x => x.id === t.dataset.id);
        if (it) {
          it.qty = Number($('#qtyInput').value) || 0;
          it.unit = $('#unitInput').value;
          it.expire = Number($('#expInput').value);
          track('edit', `修改「${it.name}」信息`);
          closeSheet(); render(); toast('已保存');
        }
        break;
      }
      /* 第 1 项：删除食材一律二次确认 */
      case 'delItem': {
        const it = state.items.find(x => x.id === t.dataset.id);
        if (it) openConfirm({
          title: '删除食材？', subtitle: '删除后不可恢复',
          body: `<div class="confirm-item">将从冰箱移除「<b>${esc(it.name)}</b>」（${esc(shelfName(it.shelf))}）。</div>`,
          act: 'confirmDelItem', data: { id: it.id }, confirmText: '确认删除'
        });
        break;
      }
      case 'confirmDelItem': {
        const it = state.items.find(x => x.id === t.dataset.id);
        if (it) { track('del', `删除「${it.name}」`); state.items = state.items.filter(x => x.id !== it.id); closeSheet(); render(); toast(`已删除「${it.name}」`); }
        break;
      }
      case 'quickDelItem': {
        e.stopPropagation();
        const it = state.items.find(x => x.id === t.dataset.id);
        if (it) openConfirm({
          title: '删除食材？', subtitle: '删除后不可恢复',
          body: `<div class="confirm-item">将从冰箱移除「<b>${esc(it.name)}</b>」。</div>`,
          act: 'confirmDelItem', data: { id: it.id }, confirmText: '确认删除'
        });
        break;
      }
      case 'moveItem': {
        const it = state.items.find(x => x.id === t.dataset.id);
        if (it) {
          const from = shelfName(it.shelf);
          it.shelf = t.dataset.shelf;
          track('move', `「${it.name}」从 ${from} 移到 ${shelfName(it.shelf)}`);
          closeSheet(); render(); toast(`已移到 ${shelfName(it.shelf)}`);
        }
        break;
      }
      case 'pickFood': {
        const shelf = openAddItem._shelf || state.fridge.compartments[0].shelves[0].id;
        addFood(t.dataset.name, t.dataset.char, t.dataset.cat, shelf, 1, true);
        break;
      }
      case 'customFood': {
        const nm = $('#newFood').value.trim();
        if (!nm) { toast('请输入食材名称'); break; }
        const qty = Number($('#newQty').value) || 1;
        const lib = FOOD_LIBRARY.find(f => f.name === nm);
        $('#newFood').value = ''; $('#newQty').value = '';
        addFood(nm, nm[0], lib ? lib.cat : 'other', t.dataset.shelf, qty, true);
        break;
      }

      /* 第 1 项：温度设置 */
      case 'editTemp': openTempEdit(Number(t.dataset.ci)); break;
      case 'pickTemp': {
        const ci = Number(t.dataset.ci);
        state.fridge.compartments[ci].temp = t.dataset.v;
        openTempEdit(ci); toast(`已选 ${t.dataset.v}，点保存生效`); break;
      }
      case 'saveTemp': {
        const ci = Number(t.dataset.ci);
        const v = ($('#tempCustom') && $('#tempCustom').value.trim()) || state.fridge.compartments[ci].temp;
        state.fridge.compartments[ci].temp = v;
        save(); closeSheet(); render(); toast(`温度已设为 ${v}`); break;
      }

      /* 建模 */
      case 'addComp': {
        state.fridge.compartments.push({
          id: uid('comp_'), name: '新分区', type: 'fridge', temp: '2~6°C',
          shelves: [{ id: uid('sh_'), name: '第一层', note: '' }]
        });
        refreshManualModel(); toast('已新增分区'); break;
      }
      case 'delComp': {
        state.fridge.compartments.splice(Number(t.dataset.ci), 1);
        refreshManualModel(); toast('已删除分区'); break;
      }
      case 'addShelf': {
        const ci = Number(t.dataset.ci);
        const shName = `第${state.fridge.compartments[ci].shelves.length + 1}层`;
        state.fridge.compartments[ci].shelves.push({ id: uid('sh_'), name: shName, note: '' });
        refreshManualModel(); toast(`已增加：${shName}`); break;
      }
      case 'delShelf': {
        const ci = Number(t.dataset.ci), si = Number(t.dataset.si);
        const sh = state.fridge.compartments[ci].shelves[si];
        state.items = state.items.filter(i => i.shelf !== sh.id);
        state.fridge.compartments[ci].shelves.splice(si, 1);
        refreshManualModel(); toast(`已删除：${sh.name}`); break;
      }
      case 'addDoor': {
        const ci = Number(t.dataset.ci);
        const c = state.fridge.compartments[ci];
        if (!c.doors) c.doors = [];
        /* 第二项：按已有数量生成不重复的名称，并按样式推断左右 */
        const n = c.doors.length + 1;
        const base = c.type === 'freezer' ? '冷冻门' : '冷藏门';
        const plan = styleDoorPlan(state.fridge.style);
        const planned = plan && plan[n - 1];
        const name = n === 1 ? base : `${base}${n}`;
        c.doors.push({
          id: uid('door_'), name,
          side: planned ? planned.side : 'single',
          hinge: planned ? planned.hinge : 'left',
          shelves: [{ id: uid('dsh_'), name: '上门格', note: '' }]
        });
        refreshManualModel(); toast(`已增加：${name}`); break;
      }
      case 'delDoor': {
        const ci = Number(t.dataset.ci), di = Number(t.dataset.di);
        const c = state.fridge.compartments[ci];
        const d = c.doors[di];
        /* 门格内的食材一并移除 */
        const ids = (d.shelves || []).map(sh => sh.id);
        state.items = state.items.filter(i => !ids.includes(i.shelf));
        c.doors.splice(di, 1);
        refreshManualModel(); toast(`已删除：${d.name}`); break;
      }
      case 'addDoorShelf': {
        const ci = Number(t.dataset.ci), di = Number(t.dataset.di);
        const d = state.fridge.compartments[ci].doors[di];
        /* 第十一轮第 2 项：保持 上/中/下 的命名习惯，新格插到「下门格」之前 */
        const names = d.shelves.map(sh => sh.name);
        let shName, pos = d.shelves.length;
        if (!names.length) shName = '上门格';
        else if (names.length === 1) shName = '下门格';
        else if (names.includes('上门格') && names.includes('下门格') && !names.includes('中门格')) {
          shName = '中门格'; pos = names.indexOf('下门格');
        } else shName = `第${names.length + 1}格`;
        d.shelves.splice(pos, 0, { id: uid('dsh_'), name: shName, note: '' });
        refreshManualModel(); toast(`已增加：${shName}（名称可改）`); break;
      }
      case 'delDoorShelf': {
        const ci = Number(t.dataset.ci), di = Number(t.dataset.di), si = Number(t.dataset.si);
        const d = state.fridge.compartments[ci].doors[di];
        const sh = d.shelves[si];
        state.items = state.items.filter(i => i.shelf !== sh.id);
        d.shelves.splice(si, 1);
        refreshManualModel(); toast(`已删除：${sh.name}`); break;
      }
      /* 第十轮第 2 项：点样式只暂存并展示示意图，不重建分区、不清空食材 */
      case 'setFridgeStyle': {
        pendingStyle = t.dataset.v;
        refreshManualModel();
        toast(`已选择：${styleLabel(pendingStyle)} · 点保存后生效`);
        break;
      }
      case 'backToModel': openManualModel(); break;
      case 'confirmStyleSwitch': applyPendingStyle(t.dataset.v); break;
      /* 第 4 项：分区上下移动（中间层可移到中间） */
      case 'moveComp': {
        const ci = Number(t.dataset.ci), dir = t.dataset.dir;
        const arr = state.fridge.compartments;
        const j = dir === 'up' ? ci - 1 : ci + 1;
        if (j < 0 || j >= arr.length) break;
        [arr[ci], arr[j]] = [arr[j], arr[ci]];
        refreshManualModel(); toast(`已${dir === 'up' ? '上' : '下'}移分区`); break;
      }
      /* 新增分区可直接指定类型（含变温/软冻/零度保鲜），随后用上下移定位 */
      case 'addCompTyped': {
        const k = t.dataset.v || 'fridge';
        const type = compTypeOf(k);
        state.fridge.compartments.push({
          id: uid('comp_'), name: type.label, type: k, temp: type.temp,
          shelves: [{ id: uid('sh_'), name: '第一层', note: '' }], doors: []
        });
        refreshManualModel(); toast(`已新增${type.label}分区`); break;
      }
      /* 门的左右/门轴方向调整 */
      case 'setDoorSide': {
        const ci = Number(t.dataset.ci), di = Number(t.dataset.di);
        const d = state.fridge.compartments[ci].doors[di];
        d.side = t.dataset.v;
        refreshManualModel(); toast(`已设为${DOOR_SIDES.find(x => x.k === d.side).label}`); break;
      }
      case 'setDoorHinge': {
        const ci = Number(t.dataset.ci), di = Number(t.dataset.di);
        const d = state.fridge.compartments[ci].doors[di];
        d.hinge = t.dataset.v;
        refreshManualModel(); toast(`已设为${HINGE_DIRS.find(x => x.k === d.hinge).label}`); break;
      }
      case 'saveFridge': {
        const nm = $('#fridgeName').value.trim();
        if (nm) state.fridge.name = nm;
        /* 第十轮第 2 项：样式切换只在最终保存时生效；有食材时先弹窗确认清空 */
        if (pendingStyle && pendingStyle !== state.fridge.style) {
          if (pendingStyle !== 'custom' && styleCompPlan(pendingStyle) && state.items.length) {
            askStyleSwitch(pendingStyle);
            break;
          }
          applyPendingStyle(pendingStyle);
          break;
        }
        track('model', '更新冰箱空间结构');
        closeSheet(); render(); toast('冰箱结构已保存');
        break;
      }
      /* 第十轮第 5 项：全部分区删完后可一键恢复默认冰箱 */
      case 'addNewFridge': {
        state.fridge.compartments = clone(styleCompPlan('double'));
        state.fridge.style = 'double'; pendingStyle = null;
        ui.openComp = null; ui.collapsed.clear(); ui.doorPage = null;
        refreshManualModel(); toast('已添加新冰箱（冷藏室 + 冷冻室）');
        break;
      }

      /* 检测结果 */
      case 'toggleDetect': {
        const idx = Number(t.dataset.id);
        window.__detectSel[idx] = !window.__detectSel[idx];
        t.querySelector('.row-check').classList.toggle('on', window.__detectSel[idx]);
        break;
      }
      case 'confirmDetect': {
        const foods = window.__detectedFoods || [];
        let added = 0, merged = 0;
        foods.forEach((f, i) => {
          if (!window.__detectSel[i]) return;
          const exist = state.items.find(x => x.name === f.name && x.shelf === f.shelf);
          if (exist) {
            /* 已有则累加数量，并刷新保鲜期 */
            exist.qty = (exist.qty || 0) + 1;
            exist.expire = Math.max(exist.expire, 5);
            merged++;
          } else {
            state.items.push({
              id: uid('i'), name: f.name, char: f.char, cat: f.cat,
              qty: 1, unit: '份', shelf: f.shelf, expire: 7
            });
            added++;
          }
        });
        track('import', `拍照识别入库 ${added} 件、合并 ${merged} 件`);
        closeSheet(); render();
        toast(added ? `已入库 ${added} 件${merged ? '，合并 ' + merged + ' 件' : ''}` : `已合并 ${merged} 件已有食材`);
        break;
      }

      /* 厨房 */
      case 'toggleKit': {
        const list = state.kitchen[t.dataset.kind];
        const x = list.find(i => i.id === t.dataset.id);
        if (x) { x.on = !x.on; track('kit', `${x.on ? '拥有' : '移除'}${x.name}`); render(); }
        break;
      }
      /* 第 9/10 项：点卡片进编辑弹窗 */
      case 'editKit': openKitEditor(t.dataset.kind, t.dataset.id); break;
      case 'saveKitEditor': {
        const kind = t.dataset.kind, id = t.dataset.id;
        const x = state.kitchen[kind].find(i => i.id === id);
        if (x) {
          const nm = $('#keName') && $('#keName').value.trim();
          const qty = $('#keQty') && $('#keQty').value.trim();
          const expRaw = $('#keExpiry') && $('#keExpiry').value;
          if (nm) x.name = nm;
          x.qty = qty || '';
          if (expRaw !== undefined && expRaw !== '') {
            x.remainingDays = Number(expRaw);
          } else if (expRaw === '') {
            delete x.remainingDays;
          }
          track('kit', `修改「${x.name}」`);
          closeSheet(); render(); toast(`已保存「${x.name}」`);
        }
        break;
      }
      case 'askDelKit': openConfirm({
        title: '删除物品？', subtitle: '损坏 / 用完后可从清单移除',
        body: `<div class="confirm-item">将从厨房清单移除「<b>${esc((state.kitchen[t.dataset.kind].find(i=>i.id===t.dataset.id)||{}).name||'该物品')}</b>」。如以后再拥有，可点「＋添加」恢复。</div>`,
        act: 'confirmDelKit', data: { kind: t.dataset.kind, id: t.dataset.id }, confirmText: '确认删除'
      }); break;
      case 'confirmDelKit': {
        const kind = t.dataset.kind, id = t.dataset.id;
        const x = state.kitchen[kind].find(i => i.id === id);
        state.kitchen[kind] = state.kitchen[kind].filter(i => i.id !== id);
        track('kit', `删除「${x ? x.name : '物品'}」`);
        closeSheet(); render(); toast(x ? `已删除「${x.name}」` : '已删除');
        break;
      }
      case 'addKit':    openAddKit(); break;
      case 'kitKind': {
        $$('#kitKindSeg button').forEach(b => b.classList.toggle('on', b.dataset.id === t.dataset.id));
        renderKitLib(t.dataset.id);
        break;
      }
      case 'pickKit': {
        const list = state.kitchen[t.dataset.kind];
        if (list.some(x => x.name === t.dataset.name && x.on)) { toast('已拥有该物品'); break; }
        list.push({ id: uid('k'), name: t.dataset.name, char: t.dataset.name[0], on: true });
        track('kit', `添加${t.dataset.name}`);
        renderKitLib(t.dataset.kind);
        render();
        toast(`已添加 ${t.dataset.name}`);
        break;
      }
      case 'addKitCustom': {
        const nm = $('#kitName').value.trim();
        if (!nm) { toast('请输入名称'); break; }
        const kind = $$('#kitKindSeg button').find(b => b.classList.contains('on')).dataset.id;
        const qty = $('#kitQty').value.trim();
        state.kitchen[kind].push({ id: uid('k'), name: nm, char: nm[0], on: true, qty: qty || '' });
        track('kit', `添加${nm}`);
        $('#kitName').value = ''; $('#kitQty').value = '';
        renderKitLib(kind); render();
        toast(`已添加 ${nm}`);
        break;
      }

      /* 菜谱 */
      case 'addRecipe':  openAddRecipe(); break;
      case 'editRecipe': openAddRecipe(t.dataset.id); break;
      case 'recipeDetail': openRecipeDetail(t.dataset.id); break;
      case 'addNeed': {
        syncRecipeForm();
        if (!window.__rp.need.includes(t.dataset.name)) window.__rp.need.push(t.dataset.name);
        renderRecipeSheet(); break;
      }
      case 'rmNeed': {
        syncRecipeForm();
        window.__rp.need = window.__rp.need.filter(x => x !== t.dataset.name);
        renderRecipeSheet(); break;
      }
      case 'addTool': {
        syncRecipeForm();
        if (!window.__rp.tools.includes(t.dataset.name)) window.__rp.tools.push(t.dataset.name);
        renderRecipeSheet(); break;
      }
      case 'rmTool': {
        syncRecipeForm();
        window.__rp.tools = window.__rp.tools.filter(x => x !== t.dataset.name);
        renderRecipeSheet(); break;
      }
      case 'addStep': {
        syncRecipeForm();
        window.__rp.steps.push('');
        renderRecipeSheet(); break;
      }
      case 'rmStep': {
        syncRecipeForm();
        window.__rp.steps.splice(Number(t.dataset.i), 1);
        renderRecipeSheet(); break;
      }
      case 'saveRecipe': {
        syncRecipeForm();
        const rp = window.__rp;
        const name = (rp.name || '').trim();
        if (!name) { toast('请填写菜品名称'); break; }
        const steps = rp.steps.map(s => String(s).trim()).filter(Boolean);
        const need = [...new Set(rp.need)];
        const data = {
          id: rp.editId || uid('r'), name,
          cat: rp.cat, char: name[0],
          time: rp.time, diff: rp.diff,
          need, tools: [...new Set(rp.tools)], steps,
          custom: true
        };
        if (rp.editId) {
          const i = state.customRecipes.findIndex(x => x.id === rp.editId);
          if (i >= 0) state.customRecipes[i] = data;
          else state.recipes.push(data);
        } else {
          state.customRecipes.push(data);
        }
        track('recipe', `保存自定义菜谱「${name}」`);
        closeSheet();
        state.tab = 'discover'; state.recTab = 'all'; render();
        toast(`已保存「${name}」`);
        break;
      }
      case 'startCooking': {
        const r = allRecipes().find(x => x.id === t.dataset.id);
        const s = scoreRecipe(r, pantryNames(), toolNames());
        closeSheet();
        toast(s.ready ? '食材齐备，开火！' : `还缺 ${s.lackCount} 样，先补齐再开火`);
        break;
      }

      /* ---------- 厨具真实图片 ---------- */
      case 'kitPhoto': {
        /* 阻止冒泡到卡片的 toggleKit */
        openKitPhoto(t.dataset.kind, t.dataset.id);
        break;
      }
      case 'kitPhotoPick': {
        const kind = t.dataset.kind, id = t.dataset.id;
        const fromCamera = t.dataset.src === 'camera';
        const x = state.kitchen[kind].find(i => i.id === id);
        if (!x) break;
        pickImageFile(async file => {
          try {
            const thumb = await readImageAsThumb(file, 320);
            x.img = thumb;
            x.imgAt = Date.now();
            track('kit', `更新「${x.name}」的实物图片`);
            closeSheet(); render();
            toast(`已为「${x.name}」换上真实图片`);
          } catch (e) {
            toast('图片读取失败，请换一张试试');
          }
        }, fromCamera);
        break;
      }
      case 'kitPhotoRemove': {
        const kind = t.dataset.kind, id = t.dataset.id;
        const x = state.kitchen[kind].find(i => i.id === id);
        if (x) {
          delete x.img; delete x.imgAt;
          track('kit', `移除「${x.name}」的图片`);
          closeSheet(); render();
          toast('已移除图片，恢复默认图标');
        }
        break;
      }

      /* 第 7 项：食材实物图片（复用厨具的压缩/存储机制） */
      case 'itemPhoto': {
        const id = t.dataset.id;
        const fromCamera = t.dataset.src === 'camera';
        const it = state.items.find(i => i.id === id);
        if (!it) break;
        pickImageFile(async file => {
          try {
            const thumb = await readImageAsThumb(file, 320);
            it.img = thumb; it.imgAt = Date.now();
            track('edit', `更新「${it.name}」的实物图片`);
            save();
            openItemMenu(id); render();
            toast(`已为「${it.name}」添加实物图`);
          } catch (e) {
            toast('图片读取失败，请换一张试试');
          }
        }, fromCamera);
        break;
      }
      case 'itemPhotoRemove': {
        const id = t.dataset.id;
        const it = state.items.find(i => i.id === id);
        if (it) {
          delete it.img; delete it.imgAt;
          save(); openItemMenu(id); render();
          toast('已移除实物图，恢复默认图标');
        }
        break;
      }
      /* 第 9 项：临期详情弹窗 */
      case 'openExpiring': openExpiring(); break;

      /* 第九轮第 3 项：快速消耗 */
      case 'openConsume': openConsume(); break;
      case 'consumeExample': {
        const el = $('#consumeText');
        if (el) { el.value = t.dataset.v; consumeDraft = parseConsumeText(el.value); renderConsumePreview(); }
        break;
      }
      case 'consumePick': {
        const seg = consumeDraft[Number(t.dataset.i)];
        if (seg) { seg.sel = Number(t.dataset.j); renderConsumePreview(); }
        break;
      }
      case 'consumeDrop': {
        consumeDraft.splice(Number(t.dataset.i), 1);
        const el = $('#consumeText');
        if (!consumeDraft.length && el) el.value = '';
        renderConsumePreview();
        break;
      }
      case 'confirmConsume': confirmConsume(); break;

      /* ---------- 周期盘点提醒 ---------- */
      case 'openCheckin': {
        /* 未指定分类时，按当前所在页推断默认盘点对象 */
        const k = t.dataset.kind || (state.tab === 'fridge' ? 'fridge'
                   : state.tab === 'kitchen' ? 'cookware'
                   : (pendingReminders()[0] ? pendingReminders()[0].kind : 'fridge'));
        openCheckin(k);
        break;
      }
      case 'checkinKind': {
        openCheckin(t.dataset.id);
        break;
      }
      case 'quickConfirm': {
        const kind = t.dataset.kind;
        const def = INVENTORY_KINDS.find(k => k.k === kind);
        confirmNoChange(kind);
        closeSheet(); render();
        toast(`已确认${def.label}无更新，下次 ${fmtDate(reminderOf(kind).nextAt)} 再提醒`);
        break;
      }
      case 'saveCheckin': {
        const kind = t.dataset.kind;
        /* 收集被划掉（划掉 = 不在了）的条目 */
        const off = $$('#checkinList .ci-row[data-ci-state="off"]').map(el => el.dataset.ciId);
        let removed = 0;
        if (kind === 'fridge') {
          const before = state.items.length;
          state.items = state.items.filter(i => !off.includes(i.id));
          removed = before - state.items.length;
        } else {
          const list = state.kitchen[kind] || [];
          list.forEach(x => {
            if (off.includes(x.id)) { x.on = false; removed++; }
          });
        }
        completeCheckin(kind);
        closeSheet(); render();
        const def = INVENTORY_KINDS.find(k => k.k === kind);
        toast(removed
          ? `已移除 ${removed} 项，其余${def.label}已确认，下次 ${fmtDate(reminderOf(kind).nextAt)} 提醒`
          : `${def.label}已确认无更新，下次 ${fmtDate(reminderOf(kind).nextAt)} 提醒`);
        break;
      }
      case 'openCycleCfg': {
        openCycleConfig();
        break;
      }
      case 'setSize': {
        state.household.size = Number(t.dataset.v);
        track('cfg', `家庭人数改为 ${state.household.size} 人`);
        openCycleConfig(); render();
        break;
      }
      case 'setFreq': {
        state.household.freq = t.dataset.v;
        const f = COOK_FREQ.find(x => x.k === t.dataset.v);
        track('cfg', `做饭频率改为 ${f.label}`);
        openCycleConfig(); render();
        break;
      }

      /* 我的 */
      case 'exportData': {
        const blob = new Blob([JSON.stringify(state, null, 2)], { type: 'application/json' });
        const a = document.createElement('a');
        a.href = URL.createObjectURL(blob);
        a.download = 'kitchenmate-data.json';
        a.click();
        toast('数据已导出');
        break;
      }
      case 'resetAll': {
        state = seedState(); render(); toast('已重置'); break;
      }
      case 'installPwa': {
        openSheet(`
          <div class="sheet-grab"></div>
          <div class="sheet-head">
            <div>
              <div class="sheet-title">安装到主屏幕</div>
              <div style="font-size:11.5px;color:var(--muted);margin-top:3px">像 App 一样全屏使用，离线可用，无需签名</div>
            </div>
            <button class="sheet-close" data-act="close">${I.x}</button>
          </div>
          <div class="sheet-body">
            <div class="pwa-steps">
              <div class="pwa-step"><span class="pn">1</span><div><b>用 Safari 打开本页</b><br><i>iPhone 上必须用 Safari，其他浏览器安装了也无法收到推送</i></div></div>
              <div class="pwa-step"><span class="pn">2</span><div><b>点底部「分享」按钮</b><br><i>方框带向上箭头的那个图标</i></div></div>
              <div class="pwa-step"><span class="pn">3</span><div><b>选「添加到主屏幕」</b><br><i>iOS 26 起「以网页 App 打开」默认开启，保持开启</i></div></div>
              <div class="pwa-step"><span class="pn">4</span><div><b>从桌面图标打开</b><br><i>全屏运行、无地址栏；首次联网打开后即可离线使用</i></div></div>
            </div>
            <div class="pwa-note">
              <b>与原生 App 的差别（诚实说明）</b><br>
              • 周期提醒：应用内红色角标提示，<b>不是</b>系统级定时通知；真正的定时推送需要服务器 + Web Push。<br>
              • 拍照识别：调用系统相机没问题，但没有端侧 Core ML 分割，当前用启发式分层兜底。<br>
              • 数据：保存在本机浏览器存储，长期不使用可能被系统清理，建议定期「导出数据」备份。
            </div>
            ${isiOS() ? '' : '<div class="pwa-note">当前不是 iOS 设备。在 Chrome/Edge 上可用地址栏的「安装应用」按钮安装。</div>'}
          </div>
          <div class="sheet-foot">
            <button class="btn block" data-act="close">知道了</button>
          </div>`);
        break;
      }
      case 'help': toast('交互原型 v0.1 · 由移动应用开发专家生成'); break;
    }
  });

  /* 输入类事件 */
  document.addEventListener('input', e => {
    const t = e.target;
    const rp = window.__rp;

    /* 第九轮第 3 项：消耗输入实时解析，但确认前不写库存 */
    if (t.id === 'consumeText') {
      consumeDraft = parseConsumeText(t.value);
      renderConsumePreview();
      return;
    }
    if (t.id && /^consume(Qty|Unit)_\d+$/.test(t.id)) {
      const i = Number(t.dataset.i);
      if (consumeDraft[i]) {
        if (t.id.startsWith('consumeQty_')) consumeDraft[i].editQty = Number(t.value);
        else consumeDraft[i].editUnit = t.value;
        refreshConsumeNote(i);
      }
      return;
    }

    /* 菜谱表单：实时写入数据源 */
    if (rp) {
      if (t.id === 'rpName') rp.name = t.value;
      if (t.id === 'rpCat')  rp.cat  = t.value;
      if (t.id === 'rpTime') rp.time = Number(t.value) || 20;
      if (t.id === 'rpDiff') rp.diff = t.value;
      if (t.dataset.step !== undefined) rp.steps[Number(t.dataset.step)] = t.value;
    }

    if (t.id === 'rpNeedInput' && t.value.includes(',')) {
      const parts = t.value.split(',').map(s=>s.trim()).filter(Boolean);
      if (rp) rp.need = [...new Set(rp.need.concat(parts))];
      t.value = '';
      renderRecipeSheet();
    }
    if (t.dataset.act === 'renameComp') {
      const c = state.fridge.compartments[Number(t.dataset.ci)];
      if (c) c[t.dataset.field] = t.value;
      if (t.dataset.field === 'type') c.temp = t.value === 'freezer' ? '-18°C' : '2~6°C';
    }
    if (t.dataset.act === 'renameShelf') {
      const c = state.fridge.compartments[Number(t.dataset.ci)];
      if (c && c.shelves[Number(t.dataset.si)]) c.shelves[Number(t.dataset.si)][t.dataset.field] = t.value;
    }
    if (t.dataset.act === 'renameDoor') {
      const c = state.fridge.compartments[Number(t.dataset.ci)];
      if (c && c.doors && c.doors[Number(t.dataset.di)]) c.doors[Number(t.dataset.di)][t.dataset.field] = t.value;
    }
    if (t.dataset.act === 'renameDoorShelf') {
      const c = state.fridge.compartments[Number(t.dataset.ci)];
      const d = c && c.doors && c.doors[Number(t.dataset.di)];
      if (d && d.shelves[Number(t.dataset.si)]) d.shelves[Number(t.dataset.si)][t.dataset.field] = t.value;
    }
  });

  document.addEventListener('change', e => {
    const t = e.target;
    const rp = window.__rp;
    if (rp && t.id === 'rpCat') rp.cat = t.value;
    if (rp && t.id === 'rpDiff') rp.diff = t.value;
  });

  document.addEventListener('keydown', e => {
    if (e.key === 'Enter' && e.target.id === 'rpNeedInput') {
      const v = e.target.value.trim();
      if (v) {
        syncRecipeForm();
        window.__rp.need = [...new Set(window.__rp.need.concat([v]))];
        e.target.value = '';
        renderRecipeSheet();
      }
    }
    if (e.key === 'Enter' && e.target.id === 'foodSearch') {
      const v = e.target.value.trim();
      if (v) {
        const lib = FOOD_LIBRARY.find(f => f.name === v);
        addFood(v, v[0], lib ? lib.cat : 'other', openAddItem._shelf || state.fridge.compartments[0].shelves[0].id);
      }
    }
  });

      /* 搜索过滤 */
  document.addEventListener('input', e => {
    if (e.target.id === 'foodSearch') {
      const q = e.target.value.trim();
      $$('#foodGrid .gitem').forEach(el => {
        el.style.display = !q || el.dataset.name.includes(q) ? '' : 'none';
      });
    }
    /* 发现页菜谱搜索：只更新结果区，保留输入焦点 */
    if (e.target.id === 'recipeSearch') {
      ui.recQuery = e.target.value;
      const box = $('#recipeResults');
      if (box) box.innerHTML = recipeResultsHTML(searchRecipes(ui.recQuery, recommend(state.recTab)));
      const wrap = e.target.closest('.recipe-search');
      if (wrap) {
        wrap.classList.toggle('has-value', !!ui.recQuery);
        /* 输入时同步清除按钮，避免整页重绘导致失焦 */
        let clear = wrap.querySelector('.rs-clear');
        if (ui.recQuery && !clear) {
          clear = document.createElement('button');
          clear.className = 'rs-clear';
          clear.dataset.act = 'clearRecipeSearch';
          clear.title = '清除搜索';
          clear.innerHTML = I.x;
          wrap.appendChild(clear);
        } else if (!ui.recQuery && clear) clear.remove();
      }
    }
  });

  /* 拖拽：跨层移动食材 */
  let dragId = null;
  document.addEventListener('dragstart', e => {
    const it = e.target.closest('[data-item]');
    if (!it) return;
    dragId = it.dataset.item;
    it.classList.add('dragging');
    e.dataTransfer.effectAllowed = 'move';
    try { e.dataTransfer.setData('text/plain', dragId); } catch (err) {}
  });
  document.addEventListener('dragend', e => {
    const it = e.target.closest('[data-item]');
    if (it) it.classList.remove('dragging');
    $$('.shelf').forEach(s => s.classList.remove('drop-target'));
    dragId = null;
  });
  document.addEventListener('dragover', e => {
    const sh = e.target.closest('.shelf');
    if (!sh || !dragId) return;
    e.preventDefault();
    e.dataTransfer.dropEffect = 'move';
    sh.classList.add('drop-target');
  });
  document.addEventListener('dragleave', e => {
    const sh = e.target.closest('.shelf');
    if (sh && !sh.contains(e.relatedTarget)) sh.classList.remove('drop-target');
  });
  document.addEventListener('drop', e => {
    const sh = e.target.closest('.shelf');
    if (!sh || !dragId) return;
    e.preventDefault();
    sh.classList.remove('drop-target');
    const it = state.items.find(x => x.id === dragId);
    if (it && it.shelf !== sh.dataset.shelf) {
      const from = shelfName(it.shelf);
      it.shelf = sh.dataset.shelf;
      track('move', `「${it.name}」从 ${from} 移到 ${shelfName(it.shelf)}`);
      render();
      toast(`「${it.name}」已移到 ${shelfName(it.shelf)}`);
    }
    dragId = null;
  });

  /* 盘点行：点击切换「在 / 不在」 */
  document.addEventListener('click', e => {
    const row = e.target.closest('.ci-row');
    if (!row) return;
    if (e.target.closest('[data-act]')) return;   /* 不干扰按钮 */
    const on = row.dataset.ciState === 'on';
    row.dataset.ciState = on ? 'off' : 'on';
    const ck = row.querySelector('.row-check');
    if (ck) ck.classList.toggle('on', !on);
    const st = row.querySelector('.ci-state');
    if (st) {
      st.textContent = on ? '没了' : '在';
      st.classList.toggle('off', on);
    }
    row.classList.toggle('is-off', on);
  });

  /* 点击空白关闭弹窗 */
  $('#overlay').addEventListener('click', e => {
    if (e.target.id === 'overlay') closeSheet();
  });
}

/* 新增食材辅助（保持弹窗打开，支持连续添加） */
function addFood(name, char, cat, shelf, qty, keepOpen) {
  if (!shelf) shelf = state.fridge.compartments[0].shelves[0].id;
  const exist = state.items.find(x => x.name === name && x.shelf === shelf);
  if (exist) {
    exist.qty = (exist.qty || 0) + (qty || 1);
  } else {
    state.items.push({
      id: uid('i'), name, char: char || name[0], cat: cat || 'other',
      qty: qty || 1, unit: '份', shelf, expire: 7
    });
  }
  track('add', `添加「${name}」到 ${shelfName(shelf)}`);
  if (keepOpen) {
    render();
    toast(`已添加「${name}」到 ${shelfName(shelf)}`);
  } else {
    closeSheet(); render();
    toast(`已添加「${name}」`);
  }
}

/* ============================================================
   启动
   ============================================================ */
function boot() {
  bindEvents();
  render();

  const tick = () => {
    const d = new Date();
    $('#sbTime').textContent = `${d.getHours()}:${String(d.getMinutes()).padStart(2,'0')}`;
  };
  tick(); setInterval(tick, 30000);

  $('#resetDemo').addEventListener('click', () => {
    state = seedState(); save(); render();
    document.querySelector('#resetDemo').textContent = '已重置 ✓';
    setTimeout(() => document.querySelector('#resetDemo').textContent = '重置演示数据', 1600);
  });

  /* 首次进入给个提示 */
  setTimeout(() => toast('试试把「鸡蛋」移走，看推荐如何变化'), 700);
}

document.addEventListener('DOMContentLoaded', boot);
