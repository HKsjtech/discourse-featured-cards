import Component from "@glimmer/component";
import { service } from "@ember/service";
import UserLink from "discourse/components/user-link";
import UserAvatarFlair from "discourse/components/user-avatar-flair";
import avatar from "discourse/helpers/avatar";
import formatDate from "discourse/helpers/format-date";
import htmlSafe from "discourse/helpers/html-safe";

export default class FeaturedCard extends Component {
  @service site;

  responsiveRatios = [1, 1.5, 2];
  displayHeight = 500;
  displayWidth = 500;

  get topic() {
    return this.args.topic;
  }

  get tag() {
    const tags = this.topic?.tags;
    if (!tags) {
      return;
    }
    return tags.find((element) =>
      settings.featured_tags.split("|").includes(element)
    );
  }

  get tagUrl() {
    return `/tag/${this.tag}`;
  }

  get srcset() {
    return this.responsiveRatios
      .map((ratio) => {
        const match = this.findBest(
          ratio * this.displayHeight,
          ratio * this.displayWidth
        );
        return `${match.url} ${ratio}x`;
      })
      .join(",");
  }

  get original() {
    return this.topic?.thumbnails?.[0];
  }

  get width() {
    return this.original?.width;
  }

  get height() {
    return this.original?.height;
  }

  get fallbackSrc() {
    return this.findBest(this.displayWidth, this.displayHeight)?.url;
  }

  findBest(maxWidth, maxHeight) {
    if (!this.topic.thumbnails) return;

    const largeEnough = this.topic.thumbnails.filter((t) => {
      if (!t.url) return false;
      return t.max_width >= maxHeight;
    });

    if (largeEnough.lastObject) {
      return largeEnough.lastObject;
    }

    return this.original;
  }

  get categoryLabel() {
    return this.truncateCategory(this.topic?.category?.name, 11);
  }

  get categoryLabelDesktop() {
    return this.truncateCategory(this.topic?.category?.name, 17);
  }

  truncateCategory(name, limit) {
    if (!name) {
      return "";
    }

    const chars = Array.from(name);
    if (chars.length <= limit) {
      return name;
    }

    return `${chars.slice(0, limit).join("")}…`;
  }

  get categoryUrl() {
    const category = this.topic?.category;
    if (category?.url) {
      return category.url;
    }
    if (!category?.slug) {
      return null;
    }
    return `/c/${category.slug}/${category.id}`;
  }

  get url() {
    const topic = this.topic;
    return topic.linked_post_number
      ? topic.urlForPostNumber(topic.linked_post_number)
      : topic.get("lastUnreadUrl");
  }

  <template>
    <div class="featured-card">
      <a class="card-content" href={{this.url}}>
        {{#if settings.show_tag}}
          <div class="discourse-tags">
            <a
              href={{this.tagUrl}}
              data-tag-name={{this.tag}}
              class="discourse-tag box"
            >{{this.tag}}</a>
          </div>
        {{/if}}
        {{#if settings.show_image}}
          <div class="card-image">
            {{#if this.topic.thumbnails}}
              <img
                src={{this.fallbackSrc}}
                srcset={{this.srcset}}
                width="100%"
                height="100%"
                alt=""
                loading="lazy"
                class="topic-thumbnail"
              />
            {{else}}
              <div class="topic-thumbnail-placeholder"></div>
            {{/if}}
          </div>
        {{/if}}
        <div class="card-details">
          {{#if settings.show_category_link}}
            <div class="topic-header">
              <div class="category-link">
                <a class="badge-category" href={{this.categoryUrl}}>
                  {{#if this.site.mobileView}}
                    {{this.categoryLabel}}
                  {{else}}
                    {{this.categoryLabelDesktop}}
                  {{/if}}
                </a>
              </div>
              <span class="topic-date">{{~formatDate
                  this.topic.createdAt
                  format="tiny"
                }}</span>
            </div>
          {{/if}}
          {{#if settings.show_title}}
            <h2 class="topic-title">{{this.topic.title}}</h2>
          {{/if}}
          {{#if settings.show_excerpt}}
            {{#if this.topic.hasExcerpt}}
              <div class="topic-excerpt">
                {{htmlSafe this.topic.excerpt}}
              </div>
            {{/if}}
          {{/if}}
          {{#if settings.show_author}}
            <div class="topic-author">
              <UserLink @user={{this.topic.creator}}>
                {{avatar this.topic.creator imageSize="medium"}}
                <div class="topic-avatar">
                  <UserAvatarFlair @user={{this.topic.creator}} />
                </div>
                {{this.topic.creator.name}}
              </UserLink>
            </div>
          {{/if}}
        </div>
      </a>
    </div>
  </template>
}
