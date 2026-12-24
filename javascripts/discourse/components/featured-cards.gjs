import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { next } from "@ember/runloop";
import { service } from "@ember/service";
import didInsert from "@ember/render-modifiers/modifiers/did-insert";
import didUpdate from "@ember/render-modifiers/modifiers/did-update";
import willDestroy from "@ember/render-modifiers/modifiers/will-destroy";
import PluginOutlet from "discourse/components/plugin-outlet";
import dIcon from "discourse/helpers/d-icon";
import FeaturedCard from "./featured-card";
import { defaultHomepage } from "discourse/lib/utilities";

const featuredTags = settings.featured_tags.replaceAll("|", " ");

function shuffle(array) {
  array = [...array];

  // https://stackoverflow.com/a/12646864
  for (let i = array.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [array[i], array[j]] = [array[j], array[i]];
  }

  return array;
}

export default class FeaturedCards extends Component {
  @service router;
  @service store;
  @service site;
  @service siteSettings;

  @tracked isLoading = true;
  @tracked list;
  @tracked selectedIndex = 0;

  pos = { top: 0, left: 0, x: 0, y: 0 };

  constructor() {
    super(...arguments);
    this.isLoading = true;
    this.loadTopics();
  }

  @action
  setupScrollListeners(element) {
    this._root = element;
    this._onScroll = () => {
      if (!this._programmaticScroll) {
        this.selectedIndex = this.activeCardIndex();
      }
      this.updateProgress();
    };
    this._onScrollEnd = () => {
      this._programmaticScroll = false;
    };
    element.addEventListener("scroll", this._onScroll, true);
    element.addEventListener("scrollend", this._onScrollEnd, true);
    window.addEventListener("resize", this._onScroll);
    this.updateProgress();
    requestAnimationFrame(() => this.updateProgress());
    this.container?.querySelectorAll(".topic-thumbnail").forEach((img) => {
      if (!img.complete) {
        img.addEventListener("load", this._onScroll, { once: true });
      }
    });
  }

  @action
  teardownScrollListeners(element) {
    element.removeEventListener("scroll", this._onScroll, true);
    element.removeEventListener("scrollend", this._onScrollEnd, true);
    window.removeEventListener("resize", this._onScroll);
    clearTimeout(this._scrollUnlock);
  }

  @action
  onCategoryChange() {
    if (!settings.scope_to_category) {
      return;
    }

    const category = this.args.category;
    if (category === this._lastCategory) {
      return;
    }

    this._lastCategory = category;
    this.loadTopics();
  }

  get container() {
    return this._root?.querySelector(".featured-cards-container");
  }

  cardElements() {
    const container = this.container;
    return container ? [...container.querySelectorAll(".featured-card")] : [];
  }

  activeCardIndex() {
    const container = this.container;
    const cards = this.cardElements();
    if (!container || !cards.length) {
      return 0;
    }

    const styles = window.getComputedStyle(container);
    const pad = parseFloat(styles.paddingLeft) || 0;
    const origin = container.getBoundingClientRect().left + pad;
    let active = 0;

    cards.forEach((card, index) => {
      const rect = card.getBoundingClientRect();
      if (rect.left - origin <= rect.width / 2) {
        active = index;
      }
    });

    return active;
  }

  selectIndex(index) {
    const count = this.cardElements().length;
    if (!count) {
      return;
    }

    this.selectedIndex = Math.min(count - 1, Math.max(0, index));
    this.scrollCardIntoView(this.selectedIndex);
    this.updateProgress();
  }

  scrollCardIntoView(index) {
    const container = this.container;
    const card = this.cardElements()[index];
    if (!container || !card) {
      return;
    }

    const styles = window.getComputedStyle(container);
    const pad = parseFloat(styles.paddingLeft) || 0;
    const max = container.scrollWidth - container.clientWidth;
    const delta =
      card.getBoundingClientRect().left -
      container.getBoundingClientRect().left -
      pad;
    const target = Math.min(max, Math.max(0, container.scrollLeft + delta));

    if (Math.abs(target - container.scrollLeft) <= 1) {
      return;
    }

    this._programmaticScroll = true;
    container.scrollTo({ left: target, behavior: "smooth" });
    clearTimeout(this._scrollUnlock);
    this._scrollUnlock = setTimeout(() => {
      this._programmaticScroll = false;
    }, 700);
  }

  scrollByCard(direction) {
    const current = Number.isInteger(this.selectedIndex)
      ? this.selectedIndex
      : this.activeCardIndex();
    this.selectIndex(current + direction);
  }

  updateProgress() {
    const container = this.container;
    const controls = this._root?.querySelector(".featured-cards-controls");
    const dots = this._root?.querySelectorAll(".featured-cards-dot");
    const prev = this._root?.querySelector(".featured-cards-prev");
    const nextButton = this._root?.querySelector(".featured-cards-next");
    if (!container || !controls) {
      return;
    }

    const cards = this.cardElements();
    const count = cards.length;
    const max = container.scrollWidth - container.clientWidth;
    const active = Math.min(
      Math.max(Number.isInteger(this.selectedIndex) ? this.selectedIndex : 0, 0),
      Math.max(count - 1, 0)
    );
    this.selectedIndex = active;

    dots?.forEach((dot, index) => {
      dot.classList.toggle("is-active", index === active);
    });

    controls.classList.toggle("is-hidden", count < 2 || max <= 1);
    if (prev) {
      prev.disabled = active <= 0;
    }
    if (nextButton) {
      nextButton.disabled = count === 0 || active >= count - 1;
    }
  }

  loadTopics() {
    const loadParams = { tags: featuredTags, period: settings.top_period };
    if (settings.featured_category > 0) {
      loadParams.category = settings.featured_category;
    }

    this.store
      .findFiltered("topicList", {
        filter: settings.topic_source,
        params: loadParams,
      })
      .then((list) => {
        this.selectedIndex = 0;
        this.list = list;
        next(this, () => {
          this.isLoading = false;
          requestAnimationFrame(() => this.updateProgress());
        });
      });
  }

  normalizeTagName(tag) {
    if (typeof tag === "string") {
      return tag;
    }
    return tag?.name ?? tag?.slug;
  }

  get filteredTopics() {
    const topics = this.list?.topics;
    if (!topics) return;

    const wanted = settings.featured_tags.split("|");
    let filteredTopics = topics.filter(
      (topic) =>
        topic.tags &&
        topic.tags
          .map((tag) => this.normalizeTagName(tag))
          .some((name) => wanted.includes(name))
    );

    if (settings.randomize_topics) {
      filteredTopics = shuffle(filteredTopics);
    }

    return filteredTopics.slice(0, settings.maximum_topic_count);
  }

  get shouldDisplay() {
    const isMobile = this.site.mobileView;
    const currentRoute = this.router.currentRoute;
    const currentRouteName = this.router.currentRouteName;

    if (isMobile && !settings.display_mobile) return false;
    if (currentRoute) {
      if (settings.show_on === "homepage") {
        return currentRouteName === `discovery.${defaultHomepage()}`;
      } else if (settings.show_on === "top_menu") {
        const topMenuRoutes = this.siteSettings.top_menu
          .split("|")
          .filter(Boolean);
        return topMenuRoutes.includes(currentRoute.localName);
      } else if (settings.show_on === "all") {
        return !(
          currentRouteName.includes("editCategory") ||
          currentRouteName.includes("admin") ||
          currentRouteName.includes("full-page-search")
        );
      } else {
        return false;
      }
    }

    return false;
  }

  get showHeading() {
    return settings.show_component_heading;
  }

  get headingText() {
    return settings.heading_text;
  }

  @action
  scrollPrev() {
    this.scrollByCard(-1);
  }

  @action
  scrollNext() {
    this.scrollByCard(1);
  }

  @action
  scrollToIndex(index) {
    this.selectIndex(Number(index));
  }

  <template>
    {{#if this.shouldDisplay}}
      <div
        class="featured-cards-root"
        {{didInsert this.setupScrollListeners}}
        {{didUpdate this.onCategoryChange @category}}
        {{willDestroy this.teardownScrollListeners}}
      >
        <PluginOutlet @name="before-featured-cards" @connectorTagName="div" />
        {{#if this.showHeading}}
          <h3 class="component-heading">{{this.headingText}}</h3>
        {{/if}}
        <div class="featured-cards-container">
          {{#each this.filteredTopics as |topic|}}
            <FeaturedCard @topic={{topic}} />
          {{/each}}
        </div>
        <div class="featured-cards-controls">
          <div class="featured-cards-dots">
            {{#each this.filteredTopics as |topic index|}}
              <button
                type="button"
                class="featured-cards-dot"
                {{on "click" (fn this.scrollToIndex index)}}
              ></button>
            {{/each}}
          </div>
          <div class="featured-cards-nav">
            <button
              type="button"
              class="featured-cards-prev"
              {{on "click" this.scrollPrev}}
            >
              {{dIcon "chevron-left"}}
            </button>
            <button
              type="button"
              class="featured-cards-next"
              {{on "click" this.scrollNext}}
            >
              {{dIcon "chevron-right"}}
            </button>
          </div>
        </div>
        <PluginOutlet @name="after-featured-cards" @connectorTagName="div" />
      </div>
    {{/if}}
  </template>
}
