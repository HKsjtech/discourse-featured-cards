# Proposal

## Why

Discourse 已废弃主题和插件中的 `.hbs` 模板文件扩展名（见 meta 公告 "Deprecating .hbs file extension in themes and plugins"，id：`discourse.hbs-extension`），并计划在 `2026.8.0-latest` 周期移除支持。当前主题组件仍使用 5 个 `.hbs` 文件（3 个 connector 模板 + 2 个组件模板）配合 classic `Component.extend` 写法，导致管理后台出现弃用横幅，浏览器控制台持续输出 `DEPRECATION NOTICE`。不迁移的话，未来的 Discourse 版本将直接无法加载本组件。

## What Changes

- 将 5 个 `.js` + `.hbs` 对合并为 5 个 `.gjs` 文件，采用 native class + `<template>` 写法，消除 `discourse.hbs-extension` 弃用警告。
- **3 个 connector**（`above-main-container`、`below-site-header`、`discovery-list-container-top`）：合并 `setupComponent` 逻辑与模板条件渲染到单个 `.gjs`，保持"三选一"渲染行为不变。
- **`featured-cards` 组件**：`Component.extend` 改为 `class extends Component`；`@discourseComputed` / `@observes` 改为 `@tracked` + getter / `@action`；`this.set/get` 改为 `@tracked` 赋值；保留全部滚动、进度点、上下切换、加载态与页面显示判断逻辑。
- **`featured-card` 组件**：`Component.extend` + `@discourseComputed` 改为 native class + getter，保留 tag、srcset、图片回退、分类标题截断、链接等全部派生逻辑。
- 删除 `javascripts/discourse/templates/components/` 目录下全部 `.hbs` 文件，组件模板迁入 `javascripts/discourse/components/*.gjs`。
- **BREAKING**（对主题设置使用者的行为变化）：`heading_text` 由 `innerHTML` 渲染改为纯文本渲染，设置中填入的 HTML 不再被解析。
- 修正 `show_on = "all"` 分支的既有判断缺陷：原实现使用 `indexOf` 返回值（数字）作条件，现改为真正"排除编辑分类、后台、全页搜索页面，其余全部显示"的逻辑。

## Capabilities

### New Capabilities

- `featured-cards-display`: 主题组件在哪些页面显示、卡片如何选取与随机排序、每个卡片的字段渲染、横向滚动与分页控件等对外可见的行为约定。
- `card-rendering`: 单张特色卡片的派生数据（标签集合、图片 srcset 与回退、分类标签截断、卡片链接）的渲染规则。

### Modified Capabilities

（无。项目此前没有已定义的 spec。）

## Impact

- 受影响代码：`javascripts/discourse/components/featured-cards.{js,hbs}`、`javascripts/discourse/components/featured-card.{js,hbs}`、`javascripts/discourse/connectors/*/featured-cards.{js,hbs}`。
- 删除文件：`javascripts/discourse/templates/components/` 下 2 个 `.hbs`，以及上述 5 个 `.js` 与 5 个 `.hbs`（内容并入 `.gjs`）。
- 不受影响：`settings.yml`、`about.json`、`locales/`、`stylesheets/`、`common/`、`desktop/`、`mobile/` 样式与设置键名保持不变。
- 依赖：目标 Discourse 版本需支持 `.gjs`（当前已产生弃用警告的版本即满足）；建议在本地 Discourse 开发环境验证，推荐可参考官方 `discourse-gjs-codemod`，但涉及 `Component.extend` 的部分需手工收尾。
- 行为变化需在验收时显式确认：`heading_text` 不再解析 HTML；`show_on = "all"` 的显示范围变为"排除指定路由后的全集"。
