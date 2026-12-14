# Tasks

## 1. 迁移前基线与环境

- [x] 1.1 在本地 Discourse 开发环境挂载本组件，记录迁移前行为基线（显示页面、卡片过滤/随机/截断、滚动与分页、各字段开关效果），确认基线观察结果存档
- [x] 1.2 确认目标站点的 Discourse 版本满足 `.gjs`、`@tracked`、`@action`、`willUpdate` 的可用性，记录并据此确定是否需回退写法

## 2. featured-card 组件迁移

- [x] 2.1 新建 `javascripts/discourse/components/featured-card.gjs`，将 `featured-card.js` 的 `@discourseComputed` 改为读取 `this.args.topic` 的 getter，把 `templates/components/featured-card.hbs` 内联为 `<template>`；确认文件存在且 `tag`、`srcset`、`fallbackSrc`、`categoryLabel*`、`categoryUrl`、`url` 逻辑与原文一致
- [x] 2.2 在模板以 `{{on}}`/普通事件绑定与 lexical `this` 引用各 getter，并确认所有 class 名（`featured-card`、`card-content`、`card-image` 等）与原 `.hbs` 一致
- [x] 2.3 手工验证卡片渲染：有/无缩略图、标签链接指向 `/tag/<tag>`、分类名在移动端 11 字符/桌面端 17 字符截断、分类链接回退与卡片跳转目标符合 `specs/card-rendering/spec.md` 各场景
- [x] 2.4 删除旧的 `javascripts/discourse/components/featured-card.js` 与 `javascripts/discourse/templates/components/featured-card.hbs`，确认引用处（`featured-cards` 模板）仍能解析到新 `.gjs`

## 3. featured-cards 组件迁移

- [x] 3.1 新建 `javascripts/discourse/components/featured-cards.gjs`，将 `list`、`isLoading`、`selectedIndex` 改为 `@tracked`，`filteredTopics`、`shouldDisplay`、`showHeading` 改为 getter；确认文件存在且导入（`Component`、`service`、`next`、`defaultHomepage`）正确
- [x] 3.2 将 `actions` 哈希改为 `@action` 方法，把 `templates/components/featured-cards.hbs` 内联为 `<template>`，用 `{{on "click" ...}}` 绑定滚动与分页控件；确认 DOM 结构与 class 名与原模板一致
- [x] 3.3 实现 `show_on="all"` 布尔化逻辑（`includes` 三类子串取反），并确认编辑分类/后台/全页搜索页面隐藏、其余页面显示，符合 `specs/featured-cards-display` 的 show_on 场景
- [x] 3.4 将标题改为纯文本 `{{this.headingText}}` 渲染，确认含 HTML 的 `heading_text` 以文本显示、不生成 HTML 元素
- [x] 3.5 将 `category` 观察改为 `willUpdate` 比较 `_lastCategory` 并保留首次不重复加载，确认 `scope_to_category` 开启时分类变化触发重新加载
- [x] 3.6 用 `did-insert`/`will-destroy` 修饰器实现 scroll/scrollend/resize 监听与卡片定位逻辑，确认横向滚动、圆点激活、上下切换、边界按钮禁用、控件隐藏行为符合 spec
- [x] 3.7 删除旧的 `featured-cards.js` 与 `templates/components/featured-cards.hbs`，并移除空的 `templates/components/` 目录，确认目录下不再有 `.hbs`

## 4. connector 迁移

- [x] 4.1 新建 `javascripts/discourse/connectors/above-main-container/featured-cards.gjs`，合并 `setupComponent` 布尔判断与 `{{#if}} featured-cards` 渲染，确认文件存在且仅当 `plugin_outlet` 匹配时渲染
- [x] 4.2 新建 `javascripts/discourse/connectors/below-site-header/featured-cards.gjs`，同上并确认 `plugin_outlet` 为 `below-site-header` 时渲染
- [x] 4.3 新建 `javascripts/discourse/connectors/discovery-list-container-top/featured-cards.gjs`，同上并确认 `plugin_outlet` 为 `discovery-list-container-top` 时渲染
- [x] 4.4 删除 3 个 connector 的旧 `.js` 与 `.hbs`，确认三个出口"三选一"渲染行为符合 `specs/featured-cards-display` 的择一渲染场景

## 5. 集成验证

- [x] 5.1 全量搜索 `javascripts/` 确认不存在 `.hbs` 文件（`find javascripts -name '*.hbs'` 返回空）
- [x] 5.2 在 Discourse 开发环境加载主题，确认浏览器控制台不再出现 `discourse.hbs-extension` 弃用提示，管理后台不再显示该横幅
- [x] 5.3 端到端走查：切换 `show_on`（homepage/top_menu/all）、`display_mobile`、`plugin_outlet`、各字段开关与 `randomize_topics`/`maximum_topic_count`，确认结果与迁移前基线一致（除 heading_text 与 show_on=all 两处已确认变化）
- [x] 5.4 确认样式无回归：卡片布局、图片 `object-fit`、标题截断、控件位置视觉与迁移前一致

## Workflow follow-up

- 在项目评审通过后归档本 change。
- 在发布说明中标注 `heading_text` 不再解析 HTML 与 `show_on="all"` 显示范围变化两项 BREAKING 行为。
