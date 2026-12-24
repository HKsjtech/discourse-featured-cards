import Component from "@glimmer/component";
import FeaturedCards from "../../components/featured-cards";

export default class FeaturedCardsConnector extends Component {
  get shouldRender() {
    return settings.plugin_outlet === "discovery-list-container-top";
  }

  <template>
    {{#if this.shouldRender}}
      <FeaturedCards @category={{@category}} />
    {{/if}}
  </template>
}
