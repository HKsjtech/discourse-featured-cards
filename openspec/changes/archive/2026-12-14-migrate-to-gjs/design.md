# Design

## Context

见 `proposal.md` 的 Why。当前实现基于 Ember classic 模型：5 个 `Component.extend`/connector 的 `.js` 文件搭配 5 个 `.hbs` 模板（其中组件模板位于 `templates/components/`）。核心复杂点：

- `featured-cards.js` 混用了 `@discourseComputed`、`@observes`、`this.set/get` 和 `actions: {}` 哈希，并直接操作 DOM（`didInsertElement` 里绑 scroll/resize 监听、`querySelector` 查卡片、`scrollTo` 平滑滚动）。
- `featured-card.js` 完全由 `@discourseComputed` 组成，派生 `tag`、`srcset`、`fallbackSrc`、`categoryLabel*`、`url` 等。
- 3 个 connector 各自在 `setupComponent` 里比较 `settings.plugin_outlet`，用模板 `{{#if}}` 撑起三选一渲染。
- `heading_text` 通过 `document.createElement("h3")` + `innerHTML` 注入。
- 全局 `settings` 在模块顶层被读取（`settings.featured_tags.replaceAll`）。

目标 Discourse 版本已支持 `.gjs`（正因如此才产生弃用警告）。约束：除 `heading_text` 纯文本化与 `show_on="all"` 修正外，其余行为须与现状一致。

## Goals / Non-Goals

**Goals:**

- 用 native class + `<template>` 的 `.gjs` 承载全部组件与 connector，消除 `discourse.hbs-extension`。
- 把 classic 响应式原语等价迁移到 `@tracked` / getter / `@action`，保持 DOM 交互行为。
- 保持所有 CSS class 名、DOM 结构、设置键名不变，样式零改动。

**Non-Goals:**

- 不改 `settings.yml`、`about.json`、`locales/`、任何 SCSS。
- 不新增功能，不修 `show_on="all"` 以外的历史逻辑瑕疵。
- 不为本项目引入构建/测试脚手架（无现有 `package.json` 或测试），验证依赖 Discourse 开发环境。

## Decisions

### D1. 采用 native class + `<template>`，而非保留 classic

全部改为 `class X extends Component { <template>...</template> }` 的 `.gjs`。理由：这是官方唯一长期路径，且 `.gjs` 无 classic 模板机制。替代方案（仅把 `.hbs` 改名为 `.gjs`）不可行——`.gjs` 不识别裸模板，必须内联 `<template>`。

### D2. 模板变量来源：lexical this

新 `.gjs` 默认使用 lexical `this`（即模板中直接 `this.xxx`），因为组件是 native class，Glimmer 原生支持。不使用 codemod 的 `--nativeLexicalThis=false` 兼容模式，避免引入 classic 语义残留。理由：更直白、更少歧义；本项目规模小，手工迁移成本可接受。

### D3. `@discourseComputed` → `@tracked` 源状态 + getter

- `featured-cards`：将 `list`、`isLoading`、`selectedIndex` 作为 `@tracked` 字段；`filteredTopics` 改为 getter，读取 `this.list`（`this.list.topics`），从而在 `list` 变化时重新求值。`shouldDisplay`、`showHeading` 改为 getter，读取 `this.site`、`this.router`、`settings`。
- `featured-card`：`topic`、`site` 通过 `@arg`/字段传入；所有 `@discourseComputed("topic.x")` 改为读取 `this.args.topic` 的 getter。为确保 `topic` 内部变化可追踪，`topic` 作为 `@tracked` 值或依赖 `args` 变化（Discourse 主题卡片场景下 `topic` 由父组件传入且不原地变动，getter 每次渲染求值即可满足需求）。
- 替代方案：保留 `@discourseComputed` 装饰器。放弃——它在 native class 中语义模糊且属被淘汰 API，与迁移目标相悖。

### D4. `@observes("category")` → `didUpdate` 修饰器

`categoryChanged` 依赖父级传入的 `category`。`.gjs`（`@glimmer/component`）不调用 classic 的 `didRender`/`willUpdate` 来响应参数变化，改用 `@ember/render-modifiers` 的 `{{did-update this.onCategoryChange @category}}` 挂在根节点上：`onCategoryChange` 比较 `@category` 与 `this._lastCategory`，`scope_to_category` 开启且变化时调用 `loadTopics()`。`did-update` 仅在参数变化后触发，首次渲染不触发，天然满足"首次不重复加载"。理由：这是 Discourse gjs 组件观察参数变化的标准做法（搜索结果与官方 Ember 指南均确认 classic 钩子无 `@glimmer/component` 等价物，应使用修饰器）。

### D5. `actions: {}` → `@action` 方法

`scrollPrev`、`scrollNext`、`scrollToIndex` 改为 `@action` 修饰的类方法，模板中以 `{{on "click" this.scrollToIndex}}` 绑定，`scrollToIndex` 接收事件或索引参数并做 `Number(...)` 归一。

### D6. DOM 交互用 `@ember/render-modifiers` 修饰器替代 classic 钩子

**关键修正**：`@glimmer/component` 的 native class **不会调用** `didInsertElement` / `willDestroyElement` / `didRender`（官方 Ember 与 Discourse gjs 实践均确认这些 classic 钩子无等价物，应改用修饰器）。因此：

- `didInsertElement` 绑 scroll/scrollend/resize 监听 → 根节点挂 `{{did-insert this.setupScrollListeners}}`，回调内 `this._root = element` 并按原参数（`capture=true`）绑定监听。
- `willDestroyElement` 解绑 → 根节点挂 `{{will-destroy this.teardownScrollListeners}}`。
- `didRender`（缓存 `container` + `updateProgress`）→ 不再缓存 `container`，改为在需要时惰性查询；在 scroll 监听回调与各 `@action` 内直接 `querySelector(".featured-cards-container")` 等价获取。`this.element` 不再使用，统一通过 `this._root`（由 `did-insert` 捕获）。
- `_onScroll`、`_programmaticScroll`、`_scrollUnlock` 作为普通实例字段保留。
- 模板需要一个根 `<div>` 承载这些修饰器。原 classic 组件的根节点即模板根（`.featured-cards-container` 在其一级子级），新增一层无 class 的包裹 `<div>` 可能影响依赖直接父选择器的布局，需在实施时核对 `stylesheets/`/`common/`/`desktop/`/`mobile/` 中的选择器，若不安全则给根 div 复用不破坏布局的 class 或把修饰器下放到 `.featured-cards-container` 上。

理由：滚动定位依赖真实 DOM 测量，保留原生监听（`capture=true`）而非 `{{on "scroll"}}`，以维持与原实现一致的捕获语义；但绑定时机与清理必须改走修饰器，否则监听会静默失效。

### D7. connector 合并为单文件 `.gjs`

每个 connector 的 `.gjs` 导出一个组件对象，内部基于 `settings.plugin_outlet` 计算布尔，并在 `<template>` 中用 `{{#if}}` 包裹 `FeaturedCard(s)`。保留 Discourse connector 的 `setupComponent(args, component)` 约定（gjs connector 仍支持该 hook），把布尔写入组件状态或直接通过 getter 计算。渲染条件与原 `.hbs` 完全一致，保证"三选一"。

### D8. `heading_text` 纯文本渲染（对应 Q2）

删除 `document.createElement`/`innerHTML`，在模板中以 `{{this.headingText}}` 文本插值输出 `<h3 class="component-heading">`。副作用：HTML 不再解析（已在 proposal 标注 BREAKING）。理由：Glimmer 不允许直接把 DOM 节点作为模板值返回；纯文本更安全。

### D9. `show_on="all"` 布尔化（对应 Q4b）

以 `!(name.includes("editCategory") || name.includes("admin") || name.includes("full-page-search"))` 计算，返回明确布尔。沿用 `includes` 子串匹配以贴近原意。理由：原文用 `indexOf` 数字真假，语义不可靠。

### D10. `settings` 读取位置

`featured_tags.replaceAll` 等模块级读取保留在模块顶层（与现在一致，Q5）；组件内读取设置的地方保持 `settings.xxx`。理由：保持行为不变，避免新增 `@service("theme-settings")` 等改动面。

### D11. 文件布局与删除

新文件位于 `javascripts/discourse/components/featured-cards.gjs`、`featured-card.gjs`、`javascripts/discourse/connectors/<outlet>/featured-cards.gjs`。删除 5 个旧 `.js`、5 个 `.hbs` 及整个 `templates/components/` 目录。理由：`.gjs` 组件模板须与类同文件，`templates/components/` 不再承载模板。

## Risks / Trade-offs

- [响应式漏追踪] `@discourseComputed` 自动收集依赖，getter 只追踪 `@tracked`/`args` → 迁移时逐字段确认哪些状态需 `@tracked`，尤其是 `list` 赋值与 `selectedIndex` 更新；在开发环境逐项手动验证。
- [`@observes` 等价触发遗漏] `categoryChanged` 改为 `willUpdate` 比较后可能首次挂载重复加载 → 用 `_lastCategory` 初值区分首次，避免多余请求。
- [connector `setupComponent` 在 gjs 中的读取方式] 若该 hook 在新版有变化，改为直接基于 `settings.plugin_outlet` 在 getter 计算布尔，行为等价。
- [`this.element` 在 Glimmer 只读] 现有代码只读取、不赋值 `this.element`，属安全；`container` 字段在 `didRender` 中赋值亦为普通字段，不受影响。
- [`heading_text` 的 HTML 失效] 已标 BREAKING，需在发布说明提示；对仅使用纯文本的站点无影响。
- [`show_on="all"` 语义变化] 部分原"碰巧正确"的页面可能因修正而改变显示范围 → 仅在启用 `all` 的站点需关注，验收时显式核对三类排除页面与常规页面。
- [版本差异] 未确认具体 Discourse 版本 → 以 `.gjs`/`@tracked`/`@action`/`willUpdate` 为最小公共基线；若目标版本较旧需回退到对应写法，在验收前确认。

## Migration Plan

1. 在本地 Discourse 开发环境挂载本组件，记录迁移前行为基线（显示页面、卡片顺序规则、滚动/分页、字段开关）。
2. 按组件 → connector 顺序创建 `.gjs`，删除对应旧 `.js`/`.hbs`。
3. 逐项对照 spec 场景手工验证。
4. 确认控制台无 `discourse.hbs-extension` 弃用提示、后台无横幅。
5. 回滚策略：迁移为纯文件替换，可整体 `git revert` 回退到 `.hbs` 版本（在支持 `.hbs` 的 Discourse 版本上仍可运行）。

## Open Questions

- 已解决：目标站点实测为 Discourse 2026.7.7，支持 `.gjs`、`@tracked`、`@action`、`@ember/render-modifiers`，无需回退写法。

## Implementation Findings（实测记录）

在 community-dev.sijiugroup.com（2026.7.7，`discourse_theme watch` 热更）实测中发现并修正了以下与初始假设不同之处：

- **gjs 严格模板作用域**：`.gjs` 模板不继承全局 helper/组件/修饰器。`theme-setting`、`format-date`、`html-safe`、`avatar`、`d-icon`、`user-link`、`user-avatar-flair`、`PluginOutlet`、`did-insert`/`did-update`/`will-destroy`、`on`、`fn` 都必须显式导入。`theme-setting` 在 gjs 中不被支持（官方提示改用 `settings.<key>`），已全部改为 `settings.x`。
- **主题内组件导入用相对路径**：`discourse/components/...` 只适用于 core；主题内 `featured-cards.gjs` 引用 `featured-card` 用 `./featured-card`，connector 引用组件用 `../../components/featured-cards`。
- **connector 写法**：对象字面量内嵌 `<template>` 会 Parse Error，须改为 `class extends Component` + getter + `<template>`。
- **`@ember/service` 的 `inject as service` 已弃用**（`importing-inject-from-ember-service`），改为 `import { service }`。
- **`topic.tags` 结构**：`store.findFiltered` 在当前版本返回的 `topic.tags` 为对象数组 `[{id,name,slug}]`（非字符串数组），过滤需归一化 tag 名（`name ?? slug`）后再与 `featured_tags` 比对。
- **进度控件初始化时机**：`did-insert` 触发时数据未到、卡片未渲染，需在数据加载完成的 `next` 回调里用 `requestAnimationFrame` 重新 `updateProgress()`，否则 `is-hidden` 会错误地停留在隐藏态。
