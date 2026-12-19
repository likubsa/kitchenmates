/* ============================================================
   厨伴 KitchenMate — 种子数据与领域常量
   ============================================================ */

/* 食材分类 → 颜色 */
const CAT = {
  veg:     { name: '蔬菜', color: '#5B8C5A' },
  meat:    { name: '肉蛋', color: '#C0574C' },
  seafood: { name: '水产', color: '#3E8E9C' },
  dairy:   { name: '乳品', color: '#D9A33F' },
  fruit:   { name: '水果', color: '#C9713F' },
  grain:   { name: '主食', color: '#A8894E' },
  spice:   { name: '调料', color: '#8A6BA8' },
  other:   { name: '其他', color: '#7C8A93' }
};

/* 菜谱分类 */
const RECIPE_CAT = {
  dish:    { name: '菜品', color: '#DD6238', icon: '菜' },
  soup:    { name: '汤品', color: '#3D7EA6', icon: '汤' },
  dessert: { name: '甜品', color: '#B0609A', icon: '甜' }
};

/* ------------------------------------------------------------
   初始冰箱结构：冷藏室 3 层 + 果蔬抽屉 + 冷藏门 3 格
                 冷冻室 2 层 + 冷冻门 1 格
   doors = 门上的储物格（冷藏室门格是乳饮/酱料/鸡蛋的主战场）
   ------------------------------------------------------------ */
/* 冰箱外观样式：以人为基准观察，side = 门在人的左/右侧，hinge = 门轴向哪侧开
   - single     单开门（一扇主门，hinge 决定左开/右开）
   - side-by-side 对开门（左右两扇，各自 hinge 向外侧开）
   - double     双开门（上下冷藏+冷冻，各自一扇门）
   - four       十字四门（上左右 + 下左右）
*/
/* 第八轮：按 GB/T 8059 与主流机型补齐 7 种门型 */
const FRIDGE_STYLES = [
  { k: 'single',      label: '单开门',      doors: '一扇主门',     hint: '多为纯冷藏，顶部带小冷冻仓' },
  { k: 'double',      label: '上1门下1门',  doors: '上冷藏下冷冻', hint: '最常见的 200~400L 机型' },
  { k: 'three',       label: '三门',        doors: '上中下三扇',   hint: '中门是变温室 / 软冷冻（用户说的“中间那层”）' },
  { k: 'side-by-side',label: '对开门',      doors: '左右两扇',     hint: '左冷冻、右冷藏，中间有竖梁' },
  { k: 'four',        label: '十字四门',    doors: '上左右下左右', hint: '上部对开通透冷藏 + 下部六抽屉冷冻' },
  { k: 'french',      label: '法式多门',    doors: '上对开下抽屉', hint: '上部对开冷藏 + 下部大抽屉冷冻' },
  { k: 'japanese',    label: '日式多门',    doors: '多室多抽屉',   hint: '冷藏/制冰/速冻/冷冻/果蔬分层' }
];
/* 间室类型：变温、软冻、零度保鲜、果蔬室按国标区分，不混为一谈 */
const COMPARTMENT_TYPES = [
  { k: 'fridge',      label: '冷藏室',   temp: '2~6°C',   color: '#5B8C5A', freeze: false },
  { k: 'variable',    label: '变温室',   temp: '-18~8°C', color: '#7A8FB5', freeze: true  },
  { k: 'soft_freeze', label: '软冷冻',   temp: '-7°C',    color: '#6E93B8', freeze: false },
  { k: 'chiller_0c',  label: '零度保鲜', temp: '0°C',     color: '#5F9EA0', freeze: false },
  { k: 'freezer',     label: '冷冻室',   temp: '-18°C',   color: '#3D7EA6', freeze: true  },
  { k: 'crisper',     label: '果蔬室',   temp: '3~8°C',   color: '#7A9E4F', freeze: false }
];
function compTypeOf(k) {
  return COMPARTMENT_TYPES.find(t => t.k === k) || COMPARTMENT_TYPES[0];
}
const DOOR_SIDES = [
  { k: 'left',  label: '左门' },
  { k: 'right', label: '右门' },
  { k: 'single',label: '单门' }
];
const HINGE_DIRS = [
  { k: 'left',  label: '左开（轴在左）' },
  { k: 'right', label: '右开（轴在右）' }
];

const SEED_FRIDGE = {
  name: '主冰箱',
  style: 'double',
  compartments: [
    {
      id: 'comp_cold', name: '冷藏室', type: 'fridge', temp: '2~6°C',
      shelves: [
        { id: 'sh_top',  name: '上层',  note: '熟食/开封' },
        { id: 'sh_mid',  name: '中层',  note: '奶制品/蛋类' },
        { id: 'sh_low',  name: '下层',  note: '生鲜/待处理' },
        { id: 'sh_draw', name: '果蔬抽屉', note: '蔬果保鲜' }
      ],
      doors: [
        {
          id: 'door_cold', name: '冷藏门', side: 'single', hinge: 'left',
          shelves: [
            { id:'dsh_c1', name:'上门格', note:'瓶装饮料/牛奶' },
            { id:'dsh_c2', name:'中门格', note:'酱料/开封调味' },
            { id:'dsh_c3', name:'下门格', note:'鸡蛋/果酱' }
          ]
        }
      ]
    },
    {
      id: 'comp_freeze', name: '冷冻室', type: 'freezer', temp: '-18°C',
      shelves: [
        { id: 'sh_f1', name: '冷冻上层', note: '速冻/面点' },
        { id: 'sh_f2', name: '冷冻下层', note: '肉类长期' }
      ],
      doors: [
        {
          id: 'door_freeze', name: '冷冻门', side: 'single', hinge: 'left',
          shelves: [
            { id:'dsh_f1', name:'冷冻门格', note:'速冻/冰袋' }
          ]
        }
      ]
    }
  ]
};

/* ------------------------------------------------------------
   冰箱内物品（分层存放，qty 单位，expire = 剩余保鲜天数）
   ------------------------------------------------------------ */
const SEED_ITEMS = [
  { id:'i01', name:'西红柿', char:'柿', cat:'veg',     qty:3,  unit:'个', shelf:'sh_low',  expire:4  },
  { id:'i02', name:'鸡蛋',   char:'蛋', cat:'meat',    qty:8,  unit:'枚', shelf:'sh_mid',  expire:12 },
  { id:'i03', name:'牛奶',   char:'奶', cat:'dairy',   qty:1,  unit:'盒', shelf:'sh_mid',  expire:3  },
  { id:'i04', name:'大白菜', char:'菜', cat:'veg',     qty:1,  unit:'颗', shelf:'sh_draw', expire:6  },
  { id:'i05', name:'胡萝卜', char:'萝', cat:'veg',     qty:4,  unit:'根', shelf:'sh_draw', expire:11 },
  { id:'i06', name:'五花肉', char:'肉', cat:'meat',    qty:400,unit:'克', shelf:'sh_f2',   expire:60 },
  { id:'i07', name:'鸡胸肉', char:'鸡', cat:'meat',    qty:300,unit:'克', shelf:'sh_low',  expire:2  },
  { id:'i08', name:'虾仁',   char:'虾', cat:'seafood', qty:200,unit:'克', shelf:'sh_f1',   expire:25 },
  { id:'i09', name:'豆腐',   char:'腐', cat:'other',   qty:1,  unit:'块', shelf:'sh_mid',  expire:3  },
  { id:'i10', name:'黄瓜',   char:'瓜', cat:'veg',     qty:2,  unit:'根', shelf:'sh_draw', expire:5  },
  { id:'i11', name:'苹果',   char:'苹', cat:'fruit',   qty:3,  unit:'个', shelf:'sh_top',  expire:9  },
  { id:'i12', name:'酸奶',   char:'酸', cat:'dairy',   qty:4,  unit:'杯', shelf:'sh_mid',  expire:1  },
  { id:'i13', name:'速冻饺子', char:'饺', cat:'grain', qty:20, unit:'个', shelf:'sh_f1',  expire:90 },
  { id:'i14', name:'芝士片', char:'芝', cat:'dairy',   qty:6,  unit:'片', shelf:'sh_top',  expire:28 },
  { id:'i15', name:'大蒜',   char:'蒜', cat:'veg',     qty:1,  unit:'头', shelf:'sh_low',  expire:18 },
  { id:'i16', name:'小葱',   char:'葱', cat:'veg',     qty:1,  unit:'把', shelf:'sh_draw', expire:3  },
  { id:'i17', name:'三文鱼', char:'鱼', cat:'seafood', qty:150,unit:'克', shelf:'sh_f2',   expire:40 },
  { id:'i18', name:'生菜',   char:'生', cat:'veg',     qty:2,  unit:'袋', shelf:'sh_draw', expire:2  },
  { id:'i19', name:'黄油',   char:'油', cat:'dairy',   qty:1,  unit:'块', shelf:'sh_mid',  expire:45 },
  { id:'i20', name:'剩饭',   char:'饭', cat:'grain',   qty:1,  unit:'盒', shelf:'sh_top',  expire:1  },
  /* 冷藏门储物格 */
  { id:'i21', name:'气泡水', char:'水', cat:'other',   qty:2,  unit:'瓶', shelf:'dsh_c1', expire:120 },
  { id:'i22', name:'酸奶',   char:'酸', cat:'dairy',   qty:2,  unit:'杯', shelf:'dsh_c1', expire:9  },
  { id:'i23', name:'沙拉酱', char:'酱', cat:'spice',   qty:1,  unit:'瓶', shelf:'dsh_c2', expire:60 },
  { id:'i24', name:'番茄酱', char:'番', cat:'spice',   qty:2,  unit:'瓶', shelf:'dsh_c2', expire:150 },
  { id:'i25', name:'果酱',   char:'酱', cat:'other',   qty:1,  unit:'罐', shelf:'dsh_c3', expire:30 },
  { id:'i26', name:'冰袋',   char:'冰', cat:'other',   qty:4,  unit:'个', shelf:'dsh_f1', expire:365 }
];

/* ------------------------------------------------------------
   厨房：厨具 / 调味品 / 常备食材（货架、大米等）
   ------------------------------------------------------------ */
const SEED_KITCHEN = {
  cookware: [
    { id:'k01', name:'炒锅',     char:'锅', on:true },
    { id:'k02', name:'汤锅',     char:'汤', on:true },
    { id:'k03', name:'蒸锅',     char:'蒸', on:true },
    { id:'k04', name:'烤箱',     char:'烤', on:true },
    { id:'k05', name:'微波炉',   char:'微', on:true },
    { id:'k06', name:'平底锅',   char:'平', on:true },
    { id:'k07', name:'砂锅',     char:'砂', on:false },
    { id:'k08', name:'空气炸锅', char:'炸', on:true },
    { id:'k09', name:'电饭煲',   char:'饭', on:true },
    { id:'k10', name:'刀具砧板', char:'刀', on:true },
    { id:'k11', name:'打蛋器',   char:'蛋', on:true },
    { id:'k12', name:'保鲜盒',   char:'盒', on:true },
    { id:'k13', name:'焯水篮',   char:'篮', on:false },
    { id:'k14', name:'量勺量杯', char:'量', on:true }
  ],
  seasoning: [
    { id:'s01', name:'盐',       char:'盐', on:true },
    { id:'s02', name:'生抽',     char:'抽', on:true },
    { id:'s03', name:'老抽',     char:'老', on:true },
    { id:'s04', name:'蚝油',     char:'蚝', on:true },
    { id:'s05', name:'食用油',   char:'油', on:true },
    { id:'s06', name:'香油',     char:'麻', on:true },
    { id:'s07', name:'料酒',     char:'酒', on:true },
    { id:'s08', name:'白胡椒粉', char:'椒', on:true },
    { id:'s09', name:'鸡精',     char:'精', on:false },
    { id:'s10', name:'豆瓣酱',   char:'酱', on:true },
    { id:'s11', name:'番茄酱',   char:'番', on:false },
    { id:'s12', name:'咖喱块',   char:'喱', on:false },
    { id:'s13', name:'花椒',     char:'麻', on:true },
    { id:'s14', name:'白芝麻',   char:'麻', on:false }
  ],
  staple: [
    { id:'p01', name:'大米',     char:'米', on:true, qty:'5kg' },
    { id:'p02', name:'面粉',     char:'粉', on:true, qty:'2kg' },
    { id:'p03', name:'挂面',     char:'面', on:true, qty:'1kg' },
    { id:'p04', name:'食用油',   char:'油', on:true, qty:'1.8L' },
    { id:'p05', name:'白糖',     char:'糖', on:true, qty:'400g' },
    { id:'p06', name:'食用油',   char:'油', on:false, qty:'1L' },
    { id:'p07', name:'淀粉',     char:'粉', on:false, qty:'300g' },
    { id:'p08', name:'红豆',     char:'豆', on:true, qty:'250g' },
    { id:'p09', name:'燕麦片',   char:'麦', on:true, qty:'500g' }
  ]
};

/* ------------------------------------------------------------
   内置菜谱库（need 中的名称用于匹配冰箱/常备/调料）
   tools 中是所需厨具
   ------------------------------------------------------------ */
const SEED_RECIPES = [
  {
    id:'r01', name:'番茄炒蛋', cat:'dish', char:'炒', time:10, diff:'简单',
    need:['西红柿','鸡蛋','小葱','食用油','盐'],
    tools:['炒锅','刀具砧板'],
    steps:['西红柿切块，鸡蛋打散加少许盐。','热油下蛋液炒至半凝固盛出。','炒西红柿至出汁，回锅鸡蛋翻匀，撒葱花出锅。']
  },
  {
    id:'r02', name:'蒜蓉西兰花', cat:'dish', char:'菜', time:12, diff:'简单',
    need:['西兰花','大蒜','盐','食用油'],
    tools:['炒锅','焯水篮'],
    steps:['西兰花掰小朵焯水。','蒜末爆香，下西兰花翻炒调味。']
  },
  {
    id:'r03', name:'青椒土豆丝', cat:'dish', char:'丝', time:15, diff:'简单',
    need:['土豆','青椒','大蒜','白醋','盐','食用油'],
    tools:['炒锅','刀具砧板'],
    steps:['土豆切细丝泡水去淀粉。','热油爆蒜，下土豆丝大火翻炒，出锅前调醋和盐。']
  },
  {
    id:'r04', name:'香煎三文鱼', cat:'dish', char:'鱼', time:18, diff:'中等',
    need:['三文鱼','黄油','盐','白胡椒粉','小葱','柠檬'],
    tools:['平底锅'],
    steps:['三文鱼两面擦干，用盐和白胡椒粉腌 10 分钟。','黄油化开，中火每面煎 3 分钟。','出锅挤柠檬汁，撒葱花。']
  },
  {
    id:'r05', name:'宫保鸡丁', cat:'dish', char:'宫', time:25, diff:'中等',
    need:['鸡胸肉','花生米','黄瓜','干辣椒','大蒜','生抽','香醋','白糖','淀粉','食用油'],
    tools:['炒锅','刀具砧板'],
    steps:['鸡胸切丁，用生抽淀粉抓匀腌 15 分钟。','调宫保汁：生抽、香醋、糖、淀粉。','爆香干辣椒蒜末，下鸡丁滑炒，加黄瓜花生米，淋汁翻匀。']
  },
  {
    id:'r06', name:'麻婆豆腐', cat:'dish', char:'麻', time:20, diff:'中等',
    need:['豆腐','牛肉末','豆瓣酱','花椒','大蒜','生抽','淀粉','小葱'],
    tools:['炒锅'],
    steps:['豆腐切块焯水去豆腥。','炒牛肉末与豆瓣酱，加水下豆腐煮 3 分钟。','勾芡两次，撒花椒粉葱花。']
  },
  {
    id:'r07', name:'清蒸虾仁', cat:'dish', char:'蒸', time:14, diff:'简单',
    need:['虾仁','小葱','大蒜','生抽','料酒'],
    tools:['蒸锅'],
    steps:['虾仁开背去虾线，淋料酒。','水开后蒸 5 分钟。','铺葱丝，淋蒸鱼豉油与热油。']
  },
  {
    id:'r08', name:'土豆炖牛腩', cat:'dish', char:'炖', time:90, diff:'较难',
    need:['牛腩','土豆','胡萝卜','洋葱','生抽','老抽','料酒','八角','姜'],
    tools:['汤锅','刀具砧板'],
    steps:['牛腩冷水下锅焯水去血沫。','炒香葱姜八角，下牛腩加生抽老抽炖 60 分钟。','加土豆胡萝卜再炖 25 分钟收汁。']
  },
  {
    id:'r09', name:'家常豆腐', cat:'dish', char:'锅', time:18, diff:'简单',
    need:['豆腐','青椒','胡萝卜','大蒜','生抽','蚝油','淀粉'],
    tools:['炒锅'],
    steps:['豆腐切三角块煎至两面金黄。','爆香蒜末，配菜翻炒，加豆腐与调味汁。','小火收汁勾薄芡。']
  },
  {
    id:'r10', name:'番茄鸡蛋汤', cat:'soup', char:'汤', time:15, diff:'简单',
    need:['西红柿','鸡蛋','小葱','盐','香油','食用油'],
    tools:['汤锅'],
    steps:['西红柿去皮切块炒出汁。','加水煮开，淋蛋液成蛋花。','调味出锅，滴香油撒葱花。']
  },
  {
    id:'r11', name:'紫菜蛋花汤', cat:'soup', char:'汤', time:8, diff:'简单',
    need:['紫菜','鸡蛋','虾皮','小葱','香油','盐'],
    tools:['汤锅'],
    steps:['水开下紫菜虾皮。','淋入蛋液，静置 5 秒再搅。','加盐香油，撒葱花。']
  },
  {
    id:'r12', name:'冬瓜排骨汤', cat:'soup', char:'汤', time:75, diff:'中等',
    need:['排骨','冬瓜','姜','料酒','盐','枸杞'],
    tools:['汤锅'],
    steps:['排骨焯水，加姜片料酒炖 45 分钟。','下冬瓜块再炖 20 分钟。','加盐枸杞即可。']
  },
  {
    id:'r13', name:'玉米胡萝卜排骨汤', cat:'soup', char:'汤', time:80, diff:'简单',
    need:['排骨','玉米','胡萝卜','姜','盐'],
    tools:['汤锅','刀具砧板'],
    steps:['排骨玉米胡萝卜切块焯水。','全部下锅大火烧开转小火炖 70 分钟。','出锅加盐。']
  },
  {
    id:'r14', name:'味噌豆腐汤', cat:'soup', char:'汤', time:12, diff:'简单',
    need:['豆腐','海带芽','味噌','小葱','味醂'],
    tools:['汤锅'],
    steps:['昆布煮出昆布水，下豆腐海带芽。','关火后化开味噌，加味醂调味，撒葱花。']
  },
  {
    id:'r15', name:'杨枝甘露', cat:'dessert', char:'甜', time:25, diff:'中等',
    need:['芒果','西柚','椰浆','淡奶油','西米','白糖'],
    tools:['搅拌机','量勺量杯'],
    steps:['西米煮 15 分钟至透明，过冷水。','芒果一半打成泥，一半切丁。','椰浆淡奶油糖混合，加芒果泥与西米，最后拌入芒果丁和西柚粒。']
  },
  {
    id:'r16', name:'红豆双皮奶', cat:'dessert', char:'甜', time:40, diff:'较难',
    need:['红豆','牛奶','蛋清','白糖'],
    tools:['汤锅','蒸锅','保鲜盒'],
    steps:['牛奶煮至微沸倒入碗中放凉结出奶皮。','沿碗边倒出牛奶，留奶皮，蛋清加糖打匀过筛回碗。','奶皮盖回，中火蒸 15 分钟，铺煮好的红豆。']
  },
  {
    id:'r17', name:'牛油果香蕉奶昔', cat:'dessert', char:'甜', time:5, diff:'简单',
    need:['牛油果','香蕉','牛奶','蜂蜜'],
    tools:['搅拌机'],
    steps:['所有材料切块入搅拌机。','打至顺滑，倒出即饮。']
  },
  {
    id:'r18', name:'草莓奶油杯', cat:'dessert', char:'甜', time:10, diff:'简单',
    need:['草莓','淡奶油','白糖'],
    tools:['保鲜盒','打蛋器'],
    steps:['淡奶油加糖打发至硬性发泡。','草莓切片铺杯，挤上奶油。']
  }
];

/* 菜谱分类下的筛选项顺序 */
const RECIPE_TABS = [
  { key:'all',     label:'全部' },
  { key:'dish',    label:'菜品' },
  { key:'soup',    label:'汤品' },
  { key:'dessert', label:'甜品' },
  { key:'ready',   label:'现在能做' },
  { key:'miss1',   label:'差一点' }
];

/* 常见食材库（新增物品时的候选建议） */
const FOOD_LIBRARY = [
  { name:'西兰花', char:'花', cat:'veg' },   { name:'青椒', char:'椒', cat:'veg' },
  { name:'土豆',   char:'土', cat:'veg' },   { name:'洋葱', char:'葱', cat:'veg' },
  { name:'茄子',   char:'茄', cat:'veg' },   { name:'冬瓜', char:'冬', cat:'veg' },
  { name:'莲藕',   char:'藕', cat:'veg' },   { name:'豆角', char:'角', cat:'veg' },
  { name:'金针菇', char:'菇', cat:'veg' },   { name:'香菇', char:'菇', cat:'veg' },
  { name:'海带',   char:'带', cat:'veg' },   { name:'紫菜', char:'菜', cat:'other' },
  { name:'排骨',   char:'排', cat:'meat' },  { name:'牛腩', char:'牛', cat:'meat' },
  { name:'牛肉',   char:'牛', cat:'meat' },  { name:'猪肉', char:'猪', cat:'meat' },
  { name:'虾皮',   char:'皮', cat:'seafood' },{ name:'带鱼', char:'鱼', cat:'seafood' },
  { name:'酸奶',   char:'酸', cat:'dairy' }, { name:'黄油', char:'油', cat:'dairy' },
  { name:'淡奶油', char:'油', cat:'dairy' }, { name:'香蕉', char:'蕉', cat:'fruit' },
  { name:'橙子',   char:'橙', cat:'fruit' }, { name:'草莓', char:'莓', cat:'fruit' },
  { name:'牛油果', char:'果', cat:'fruit' }, { name:'芒果', char:'芒', cat:'fruit' },
  { name:'西柚',   char:'柚', cat:'fruit' }, { name:'柠檬', char:'柠', cat:'fruit' },
  { name:'西米',   char:'米', cat:'grain' }, { name:'糯米粉', char:'糯', cat:'grain' },
  { name:'淀粉',   char:'粉', cat:'grain' }, { name:'味噌', char:'噌', cat:'other' },
  { name:'蜂蜜',   char:'蜜', cat:'other' }, { name:'花生米', char:'花', cat:'other' },
  { name:'枸杞',   char:'枸', cat:'other' }, { name:'八角', char:'八', cat:'spice' },
  { name:'干辣椒', char:'椒', cat:'spice' }
];

/* 厨房物品库（新增厨具/调料候选） */
const TOOL_LIBRARY = [
  '空气炸锅','电饭煲','破壁机','烤箱','砂锅','奶锅','漏勺','捞面勺','筷子','勺子',
  '削皮刀','开瓶器','厨房秤','温度计','便当盒','冰袋','雪糕模具','面包机','电饭煲'
];
const SEASONING_LIBRARY = [
  '盐','糖','生抽','老抽','蚝油','料酒','香油','芝麻油','白胡椒粉','黑胡椒粉','鸡精',
  '味精','豆瓣酱','甜面酱','番茄酱','咖喱块','花椒','八角','桂皮','孜然','辣椒粉',
  '十三香','白芝麻','孜然粒','柠檬汁','鱼露','蒸鱼豉油'
];

/* ------------------------------------------------------------
   周期盘点提醒 —— 依据「家庭人数 × 做饭频率」推算周期
   ------------------------------------------------------------ */

/** 做饭频率档位：factor 越小 = 消耗越快 = 盘点周期越短 */
const COOK_FREQ = [
  { k:'daily', label:'几乎每天做', short:'每天', factor:0.50, perWeek:'≥7 次' },
  { k:'w5',    label:'每周 4-5 次', short:'4-5次/周', factor:0.68, perWeek:'4-5 次' },
  { k:'w3',    label:'每周 3 次',   short:'3次/周',  factor:0.85, perWeek:'3 次' },
  { k:'w2',    label:'每周 2 次',   short:'2次/周',  factor:1.00, perWeek:'2 次' },
  { k:'w1',    label:'每周 1 次',   short:'1次/周',  factor:1.30, perWeek:'1 次' },
  { k:'rare',  label:'很少做',      short:'<1次/周', factor:1.70, perWeek:'不足 1 次' }
];

/** 家庭人数对应的系数：人越多消耗越快，但冰箱补货频率受采购批量约束 */
const HOUSEHOLD_FACTOR = [1, 0.92, 0.84, 0.78, 0.74, 0.70];

/**
 * 四类被盘点对象的周期权重（相对冰箱食材周期）
 * 冰箱食材消耗最快 → 周期最短；厨具几乎不变 → 周期最长
 */
const INVENTORY_KINDS = [
  { k:'fridge',    label:'冰箱食材', weight:1.0,  min:1,  max:21, icon:'冰箱' },
  { k:'seasoning', label:'调味品',   weight:2.6,  min:5,  max:90, icon:'调料' },
  { k:'staple',    label:'常备食材', weight:2.0,  min:3,  max:60, icon:'米面' },
  { k:'cookware',  label:'厨具',     weight:4.5,  min:14, max:180, icon:'厨具' }
];

/**
 * 核心算法：由人数与频率推出冰箱食材的盘点周期（天）
 * base = 7 天（1 人 / 每周 3 次 的基准）
 */
function computeBaseCycle(householdSize, freqKey) {
  const f = COOK_FREQ.find(x => x.k === freqKey) || COOK_FREQ[2];
  const sizeF = HOUSEHOLD_FACTOR[Math.min(Math.max(householdSize,1),6) - 1];
  return Math.max(1, Math.round(7 * sizeF * f.factor));
}

/** 各类别的盘点周期（天） */
function computeCycleDays(kind, householdSize, freqKey) {
  const def = INVENTORY_KINDS.find(x => x.k === kind);
  if (!def) return 7;
  const base = computeBaseCycle(householdSize, freqKey);
  return Math.min(def.max, Math.max(def.min, Math.round(base * def.weight)));
}

/* ------------------------------------------------------------
   HowToCook 内置菜谱适配
   把四段式结构（材料/处理/配比/烹饪）转成推荐引擎所需的扁平字段，
   同时保留完整四段供详情展示。推荐引擎零改动。
   ------------------------------------------------------------ */
function adaptHowToCook(raw) {
  if (!raw || !Array.isArray(raw.recipes)) return [];
  const diffLabel = (n) => n == null ? '普通' : (n <= 2 ? '简单' : (n === 3 ? '中等' : '较难'));
  const parseMinutes = (r) => {
    // 优先从简介提取「X 分钟/小时」，否则按烹饪步数估算
    const m = (r.description || '').match(/(\d+)\s*(分钟|小时)/);
    if (m) return m[2] === '小时' ? parseInt(m[1]) * 60 : parseInt(m[1]);
    const n = (r.cooking || []).filter(s => s.version === 'default' || s.version == null).length;
    return Math.max(10, n * 4);
  };
  const defaultSteps = (r) => {
    const list = (r.cooking || []).filter(s => s.version === 'default' || s.version == null);
    const src = list.length ? list : (r.cooking || []);
    return src.slice().sort((a, b) => a.order - b.order).map(s => s.text);
  };

  return raw.recipes.map(r => {
    const ings = r.ingredients || [];
    // 匹配只用非可选的食材/调料；可选材料与厨具不参与"缺料"判断
    const need = ings.filter(i => i.kind !== 'tool' && !i.optional).map(i => i.name);
    const tools = ings.filter(i => i.kind === 'tool' && !i.optional).map(i => i.name);
    // Demo 只有 dish/soup/dessert 三类，其余归入 dish
    const cat = (r.category === 'soup' || r.category === 'dessert') ? r.category : 'dish';
    return {
      // 引擎字段
      id: r.id,
      name: r.name,
      cat,
      char: r.name.charAt(0),
      time: parseMinutes(r),
      diff: diffLabel(r.difficulty),
      need,
      tools,
      steps: defaultSteps(r),
      // 四段详情字段
      detail: {
        description: r.description || '',
        difficulty: r.difficulty,
        calories: r.calories,
        categoryLabel: r.categoryLabel || '',
        ingredients: r.ingredients || [],
        optionalIngredients: r.optionalIngredients || [],
        prep: r.prep || [],
        ratios: r.ratios || [],
        cooking: r.cooking || [],
        notes: r.notes || [],
        needsReview: !!r.needsReview,
        sourceUrl: r.sourceUrl || ''
      },
      builtin: true
    };
  });
}
