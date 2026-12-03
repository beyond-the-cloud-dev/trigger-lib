<script setup>
import { computed } from 'vue';
import { useRoute } from 'vitepress';
import VPNavBarMenuLink from 'vitepress/dist/client/theme-default/components/VPNavBarMenuLink.vue';
import VPNavScreenMenuLink from 'vitepress/dist/client/theme-default/components/VPNavScreenMenuLink.vue';

const props = defineProps({
  text: { type: String, required: true },
  link: { type: String, required: true },
  activeMatch: { type: String, default: undefined },
  versions: { type: Array, required: true },
  screenMenu: { type: Boolean, default: false }
});

const route = useRoute();

const item = computed(() => {
  const version = props.versions.find(v => route.path.startsWith(`/${v}/`));
  if (!version) {
    return {
      text: props.text,
      link: props.link,
      activeMatch: props.activeMatch ?? props.link
    };
  }

  const link = `/${version}${props.link}`;
  const versionMatch = `^/${version.replace(/\./g, '\\.')}/`;
  const activeMatch = props.activeMatch?.startsWith('^/')
    ? props.activeMatch.replace('^/', versionMatch)
    : link;

  return { text: props.text, link, activeMatch };
});
</script>

<template>
  <VPNavScreenMenuLink v-if="screenMenu" :item="item" />
  <VPNavBarMenuLink v-else :item="item" />
</template>
