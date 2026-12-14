# featured-cards-display Specification

## Purpose

定义 Featured Cards 主题组件在哪些页面显示、如何挑选与排序特色主题、以及卡片列表区的横向滚动与分页控件等对外可见行为，供站点管理员在主题设置中配置并在前台观察。

## Requirements

### Requirement: 组件仅在符合设置条件的页面显示

组件 SHALL 依据主题设置 `show_on`、`display_mobile` 决定是否渲染。移动端视图下，当 `display_mobile` 关闭时 SHALL 不显示；`show_on` 为 `homepage` 时 SHALL 仅在首页路由（`discovery.<defaultHomepage>`）显示；为 `top_menu` 时 SHALL 仅在站点 `top_menu` 站点设置所列的路由显示。

#### Scenario: 移动端关闭时隐藏
- **WHEN** 当前为移动端视图且主题设置 `display_mobile` 为关闭
- **THEN** 组件不渲染任何卡片内容

#### Scenario: 仅在首页显示
- **WHEN** `show_on` 为 `homepage` 且当前路由为站点默认首页
- **THEN** 组件显示
- **AND** 当路由为其它页面时组件不显示

#### Scenario: 仅在顶部菜单页面显示
- **WHEN** `show_on` 为 `top_menu` 且当前路由属于 `top_menu` 站点设置中的项
- **THEN** 组件显示

### Requirement: show_on 为 all 时排除指定页面

当 `show_on` 为 `all` 时，组件 SHALL 在路由名包含 `editCategory`、`admin`、`full-page-search` 的页面隐藏，在其余所有页面显示。该判断 MUST 使用布尔逻辑得出明确的真/假结果，不得依赖 `indexOf` 返回的数字真假性。

#### Scenario: 排除后台页面
- **WHEN** `show_on` 为 `all` 且当前路由名包含 `admin`
- **THEN** 组件不显示

#### Scenario: 排除全页搜索
- **WHEN** `show_on` 为 `all` 且当前路由名包含 `full-page-search`
- **THEN** 组件不显示

#### Scenario: 其它页面显示
- **WHEN** `show_on` 为 `all` 且当前路由名不包含上述任一子串
- **THEN** 组件显示

### Requirement: 三个插件出口择一渲染

组件提供 `above-main-container`、`below-site-header`、`discovery-list-container-top` 三个插件出口。组件 SHALL 仅在与主题设置 `plugin_outlet` 相匹配的那一个出口渲染卡片，其余出口渲染为空。

#### Scenario: 仅在选中的出口渲染
- **WHEN** 主题设置 `plugin_outlet` 为 `below-site-header`
- **THEN** 只有 `below-site-header` 出口出现卡片
- **AND** `above-main-container` 与 `discovery-list-container-top` 出口不出现卡片

### Requirement: 组件标题为纯文本渲染

当主题设置 `show_component_heading` 开启时，组件 SHALL 以纯文本形式渲染 `heading_text` 的内容作为标题。标题文本中的 HTML 标记 MUST 不被解析为 HTML，而是按原样作为文本显示。

#### Scenario: 标题按纯文本显示
- **WHEN** `show_component_heading` 开启且 `heading_text` 含有 HTML 标记
- **THEN** 标题元素显示该标记的原始文本
- **AND** 不生成对应的 HTML 元素

#### Scenario: 关闭标题
- **WHEN** `show_component_heading` 关闭
- **THEN** 不渲染标题元素

### Requirement: 特色主题的选取、过滤与排序

组件 SHALL 依据 `topic_source`、`featured_category`、`featured_tags` 与 `top_period` 请求主题列表，并仅保留标签集合与 `featured_tags` 有交集的候选主题。当 `randomize_topics` 开启时，组件 SHALL 对结果打乱顺序，并在每次重新求值时重新打乱。最终 SHALL 最多返回 `maximum_topic_count` 张卡片。

#### Scenario: 只保留匹配标签的主题
- **WHEN** 候选主题中部分主题的标签与 `featured_tags` 无交集
- **THEN** 这些主题不出现在卡片中

#### Scenario: 随机化时重新打乱
- **WHEN** `randomize_topics` 开启且列表数据重新求值
- **THEN** 卡片顺序被重新随机

#### Scenario: 按最大数量截断
- **WHEN** 过滤后的主题数量超过 `maximum_topic_count`
- **THEN** 只渲染前 `maximum_topic_count` 张卡片

### Requirement: 加载态与分类作用域

组件 SHALL 在主题数据加载完成前处于加载中状态，加载完成后切换到已加载状态。当 `scope_to_category` 开启时，组件 SHALL 在当前分类变化后重新加载主题。

#### Scenario: 加载完成后切换状态
- **WHEN** 主题列表请求完成
- **THEN** 组件的加载中状态关闭

#### Scenario: 分类变化时重新加载
- **WHEN** `scope_to_category` 开启且当前分类发生变化
- **THEN** 组件重新请求主题列表

### Requirement: 卡片横向滚动与分页控件

组件 SHALL 提供可横向滚动的卡片容器、与卡片数量对应的进度圆点，以及上一张/下一张按钮。点击圆点或按钮 SHALL 将对应卡片滚动到可视位置并更新当前激活圆点。当卡片不足两张或无需滚动时，控件 SHALL 隐藏；位于边界时相应按钮 SHALL 禁用。

#### Scenario: 点击下一张滚动到下一卡片
- **WHEN** 卡片多于一张且用户点击下一张按钮
- **THEN** 视图滚动到下一张卡片
- **AND** 对应圆点变为激活

#### Scenario: 无需滚动时隐藏控件
- **WHEN** 只有一张卡片或容器无需滚动
- **THEN** 分页控件隐藏

#### Scenario: 首张时上一张按钮禁用
- **WHEN** 当前激活的是第一张卡片
- **THEN** 上一张按钮处于禁用状态
