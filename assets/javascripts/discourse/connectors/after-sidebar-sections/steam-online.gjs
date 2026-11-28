import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { service } from "@ember/service";
import boundAvatarTemplate from "discourse/helpers/bound-avatar-template";
import { ajax } from "discourse/lib/ajax";
import { modifier } from "ember-modifier";
import I18n from "discourse-i18n";

const REFRESH_INTERVAL = 2 * 60 * 1000; // so oft wie der Server-Cache

export default class SteamOnline extends Component {
  static shouldRender(_args, context) {
    return (
      context.siteSettings.steam_login_enabled &&
      context.siteSettings.steam_online_box_enabled &&
      !!context.currentUser
    );
  }

  @service siteSettings;

  @tracked users = [];

  // Die Box wird in einen eigenen Container gerendert, der ans Ende der Seitenleiste
  // gehängt wird (vor der Fußleiste). So steht sie unter anderen Boxen am selben Platz (z. B. "Gerade online"),
  // egal in welcher Reihenfolge Plugins und Themes geladen werden.
  container = document.createElement("div");

  placeContainer = modifier((marker) => {
    this.container.className = "steam-online-box-container";
    const parent = marker.parentElement;
    // Die Fußleiste der Seitenleiste (+ und Tastatur-Buttons) bleibt ganz unten
    const footer = parent?.querySelector(":scope > .sidebar-footer-wrapper");
    parent?.insertBefore(this.container, footer || null);
    return () => this.container.remove();
  });

  constructor() {
    super(...arguments);
    this.load();
    this.timer = setInterval(() => {
      if (!document.hidden) {
        this.load();
      }
    }, REFRESH_INTERVAL);
  }

  willDestroy() {
    super.willDestroy(...arguments);
    clearInterval(this.timer);
  }

  async load() {
    try {
      const result = await ajax("/steam-auth/online.json");
      if (!this.isDestroying && !this.isDestroyed) {
        this.users = (result.users || []).map((user) => ({
          ...user,
          title: this.titleFor(user),
        }));
      }
    } catch {
      // Box einfach ausblenden, wenn Steam gerade nicht erreichbar ist
      if (!this.isDestroying && !this.isDestroyed) {
        this.users = [];
      }
    }
  }

  titleFor(user) {
    const name = user.name || user.username;
    const status = user.game
      ? I18n.t("steam_online.playing", { game: user.game })
      : I18n.t(`steam_online.states.${user.state}`);
    const steamName =
      user.steam_name && user.steam_name !== name ? ` (${user.steam_name})` : "";
    return `${name}${steamName} – ${status}`;
  }

  get visibleUsers() {
    return this.users.slice(0, this.siteSettings.steam_online_box_max_users);
  }

  get hiddenCount() {
    return this.users.length - this.visibleUsers.length;
  }

  get heading() {
    return I18n.t("steam_online.title");
  }

  get countLabel() {
    return I18n.t("steam_online.count", { count: this.users.length });
  }

  <template>
    <span hidden {{this.placeContainer}}></span>
    {{#in-element this.container insertBefore=null}}
    {{#if this.users.length}}
      <div class="steam-online-box">
        <div class="steam-online-box__header">
          <span class="steam-online-box__dot"></span>
          <span class="steam-online-box__title">{{this.heading}}</span>
          <span class="steam-online-box__count">{{this.countLabel}}</span>
        </div>
        <div class="steam-online-box__users">
          {{#each this.visibleUsers as |user|}}
            <a
              href={{user.profile_url}}
              target="_blank"
              rel="noopener noreferrer"
              title={{user.title}}
              class="steam-online-box__user
                steam-online-box__user--{{user.state}}
                {{if user.game 'steam-online-box__user--in-game'}}"
            >
              {{boundAvatarTemplate user.avatar_template "medium"}}
            </a>
          {{/each}}
          {{#if this.hiddenCount}}
            <span class="steam-online-box__more">+{{this.hiddenCount}}</span>
          {{/if}}
        </div>
      </div>
    {{/if}}
    {{/in-element}}
  </template>
}
