import { useBackend, useLocalState } from '../backend';
import {
  Button,
  Dimmer,
  Icon,
  LabeledList,
  Section,
  Stack,
  Tabs,
} from '../components';
import { Window } from '../layouts';

export const PersonalCrafting = (props) => {
  const { act, data } = useBackend();
  const { book, busy, display_craftable_only, display_compact } = data;
  const crafting_recipes = data.crafting_recipes || {};
  // Sort everything into flat categories
  const categories = [];
  const recipes = [];
  for (let category of Object.keys(crafting_recipes)) {
    const subcategories = crafting_recipes[category];
    if ('has_subcats' in subcategories) {
      for (let subcategory of Object.keys(subcategories)) {
        if (subcategory === 'has_subcats') {
          continue;
        }
        // Push category
        categories.push({
          name: subcategory,
          category,
          subcategory,
        });
        // Push recipes
        const _recipes = subcategories[subcategory];
        for (let recipe of _recipes) {
          recipes.push({
            ...recipe,
            category: subcategory,
          });
        }
      }
      continue;
    }
    // Push category
    categories.push({
      name: category,
      category,
    });
    // Push recipes
    const _recipes = crafting_recipes[category];
    for (let recipe of _recipes) {
      recipes.push({
        ...recipe,
        category,
      });
    }
  }
  // Sort out the tab state
  const [tab, setTab] = useLocalState('tab', categories[0]?.name);
  const shownRecipes = recipes.filter((recipe) => recipe.category === tab);
  return (
    <Window
      title={book ? 'Recipe Book' : 'Crafting'}
      theme="mojavesun"
      width={700}
      height={700}
    >
      <Window.Content>
        <Stack fill>
          <Stack.Item grow={1}>
            <Section fill scrollable title="Category">
              <Tabs vertical>
                {categories.map((category) => (
                  <Tabs.Tab
                    height={2}
                    key={category.name}
                    selected={category.name === tab}
                    onClick={() => {
                      setTab(category.name);
                      act('set_category', {
                        category: category.category,
                        subcategory: category.subcategory,
                      });
                    }}
                  >
                    {category.name}
                  </Tabs.Tab>
                ))}
              </Tabs>
            </Section>
          </Stack.Item>
          <Stack.Item grow={3}>
            <Section
              fill
              title="Recipes"
              buttons={
                <>
                  <Button.Checkbox
                    content="Compact"
                    checked={display_compact}
                    onClick={() => act('toggle_compact')}
                  />
                  <Button.Checkbox
                    content={book ? 'Have Materials Only' : 'Craftable Only'}
                    checked={display_craftable_only}
                    onClick={() => act('toggle_recipes')}
                  />
                </>
              }
            >
              <Section fill scrollable>
                {busy ? (
                  <Dimmer fontSize="32px">
                    <Icon name="cog" spin={1} />
                    {' Crafting...'}
                  </Dimmer>
                ) : (
                  <CraftingList craftables={shownRecipes} />
                )}
              </Section>
            </Section>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};

const CraftingList = (props) => {
  const { craftables = [] } = props;
  const { act, data } = useBackend();
  const {
    book,
    craftability = {},
    have_materials = {},
    display_compact,
    display_craftable_only,
  } = data;
  return craftables.map((craftable) => {
    const ready = book
      ? have_materials[craftable.ref]
      : craftability[craftable.ref];
    if (display_craftable_only && !ready) {
      return null;
    }
    // The recipe book only shows what you have, beside the name where it can't scroll out of sight. Making happens at
    // the bench.
    const title = book ? (
      <>
        <Icon
          name={ready ? 'check' : 'times'}
          color={ready ? 'good' : 'grey'}
          mr={1}
        />
        {craftable.name}
      </>
    ) : (
      craftable.name
    );
    const action = book ? null : (
      <Button
        icon="cog"
        content="Craft"
        disabled={!ready}
        tooltip={craftable.tool_text && 'Tools needed: ' + craftable.tool_text}
        tooltipPosition="left"
        onClick={() =>
          act('make', {
            recipe: craftable.ref,
          })
        }
      />
    );
    // Compact display
    if (display_compact) {
      return (
        <LabeledList.Item
          key={craftable.name}
          label={title}
          className="candystripe"
          buttons={action}
        >
          {craftable.req_text}
          {!!book && ' (' + craftable.station + ')'}
        </LabeledList.Item>
      );
    }
    // Full display
    return (
      <Section key={craftable.name} title={title} level={2} buttons={action}>
        <LabeledList>
          {!!book && (
            <LabeledList.Item label="Made at">
              {craftable.station}
            </LabeledList.Item>
          )}
          {!!craftable.req_text && (
            <LabeledList.Item label="Required">
              {craftable.req_text}
            </LabeledList.Item>
          )}
          {!!craftable.catalyst_text && (
            <LabeledList.Item label="Catalyst">
              {craftable.catalyst_text}
            </LabeledList.Item>
          )}
          {!!craftable.tool_text && (
            <LabeledList.Item label="Tools">
              {craftable.tool_text}
            </LabeledList.Item>
          )}
        </LabeledList>
      </Section>
    );
  });
};
