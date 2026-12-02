import { useBackend, useLocalState } from '../backend';
import {
  Box,
  Button,
  Dropdown,
  Input,
  LabeledList,
  NoticeBox,
  NumberInput,
  ProgressBar,
  Section,
  Stack,
  Table,
  Tabs,
} from '../components';
import { Window } from '../layouts';

const resultColor = {
  miss: 'grey',
  stopped: 'average',
  'armor took it': 'good',
  through: 'bad',
};

const ItemPicker = (props) => {
  const { act, data } = useBackend();
  const { lane } = props;
  const [query, setQuery] = useLocalState('item_query_' + lane.index, '');
  const q = query.toLowerCase();
  const matches =
    q.length < 2
      ? []
      : data.wearables
          .filter(
            (w) =>
              w.name.toLowerCase().includes(q) ||
              w.path.toLowerCase().includes(q),
          )
          .slice(0, 12);
  return (
    <Box>
      <Input
        fluid
        placeholder="Search clothing to wear on top..."
        value={query}
        onInput={(e, value) => setQuery(value)}
      />
      {matches.map((w) => (
        <Button
          key={w.path}
          fluid
          icon="plus"
          tooltip={w.path}
          onClick={() => act('add_item', { lane: lane.index, path: w.path })}
        >
          {w.name}
        </Button>
      ))}
    </Box>
  );
};

const LaneSetup = (props) => {
  const { act, data } = useBackend();
  const { lane } = props;
  const set = (action, params) =>
    act(action, { lane: lane.index, ...params });
  const round = data.rounds.find((r) => r.path === lane.round);
  return (
    <Section title="Setup">
      <LabeledList>
        <LabeledList.Item label="Loadout">
          <Dropdown
            width="100%"
            options={data.loadouts}
            selected={lane.loadout}
            onSelected={(value) => set('loadout', { value })}
          />
        </LabeledList.Item>
        <LabeledList.Item label="Also wearing">
          {lane.extra.length === 0 && <Box color="label">nothing extra</Box>}
          {lane.extra.map((name, i) => (
            <Button
              key={i}
              icon="times"
              onClick={() => set('remove_item', { index: i + 1 })}
            >
              {name}
            </Button>
          ))}
          <ItemPicker lane={lane} />
        </LabeledList.Item>
        <LabeledList.Item label="Round">
          <Dropdown
            width="100%"
            options={data.rounds.map((r) => ({
              displayText: `${r.name} (dmg ${r.damage}, power ${r.power})`,
              value: r.path,
            }))}
            selected={lane.round}
            displayText={
              round
                ? `${round.name} (dmg ${round.damage}, power ${round.power})`
                : lane.round
            }
            onSelected={(path) => set('round', { path })}
          />
        </LabeledList.Item>
        <LabeledList.Item label="Aim at">
          {data.zones.map((zone) => (
            <Button
              key={zone}
              selected={lane.zone === zone}
              onClick={() => set('zone', { value: zone })}
            >
              {zone}
            </Button>
          ))}
          <Button.Checkbox
            checked={lane.exact}
            tooltip="Off: shots can stray to another limb, as in a real fight."
            onClick={() => set('exact')}
          >
            Always hit the aimed limb
          </Button.Checkbox>
        </LabeledList.Item>
        <LabeledList.Item label="Distance">
          <NumberInput
            value={lane.distance}
            minValue={1}
            maxValue={data.max_distance}
            step={1}
            unit="tiles"
            onChange={(value) => set('distance', { value })}
          />
        </LabeledList.Item>
        <LabeledList.Item label="Volley">
          <NumberInput
            value={lane.shots}
            minValue={1}
            maxValue={30}
            step={1}
            unit="shots"
            onChange={(value) => set('shots', { value })}
          />{' '}
          <NumberInput
            value={lane.interval}
            minValue={0.1}
            maxValue={5}
            step={0.1}
            format={(v) => v.toFixed(1)}
            unit="s apart"
            onChange={(value) => set('interval', { value })}
          />
        </LabeledList.Item>
      </LabeledList>
    </Section>
  );
};

const LaneStatus = (props) => {
  const { lane } = props;
  const s = lane.status;
  if (!s.stat) {
    return <NoticeBox>No dummy. Respawn it.</NoticeBox>;
  }
  return (
    <Section title={`Dummy: ${s.stat}`}>
      <LabeledList>
        <LabeledList.Item label="Health">
          <ProgressBar
            value={s.health}
            minValue={-100}
            maxValue={100}
            ranges={{ good: [50, 100], average: [0, 50], bad: [-100, 0] }}
          >
            {s.health}
          </ProgressBar>
        </LabeledList.Item>
        <LabeledList.Item label="Blood">
          <ProgressBar
            value={s.blood}
            maxValue={560}
            ranges={{ good: [500, 600], average: [336, 500], bad: [0, 336] }}
          >
            {s.blood}
          </ProgressBar>
        </LabeledList.Item>
        <LabeledList.Item label="Pain / oxy">
          {s.pain} / {s.oxy}
        </LabeledList.Item>
      </LabeledList>
      <Table mt={1}>
        <Table.Row header>
          <Table.Cell>Limb</Table.Cell>
          <Table.Cell>Brute</Table.Cell>
          <Table.Cell>Burn</Table.Cell>
        </Table.Row>
        {s.parts.map((p) => (
          <Table.Row key={p.name}>
            <Table.Cell>{p.name}</Table.Cell>
            <Table.Cell color={p.brute ? 'bad' : 'label'}>{p.brute}</Table.Cell>
            <Table.Cell color={p.burn ? 'average' : 'label'}>
              {p.burn}
            </Table.Cell>
          </Table.Row>
        ))}
      </Table>
      {s.organs.length > 0 && (
        <Box mt={1}>
          <Box bold>Organs</Box>
          {s.organs.map((o) => (
            <Box key={o.name} color="bad">
              {o.name}: {o.damage}
            </Box>
          ))}
        </Box>
      )}
      {s.armor.length > 0 && (
        <Box mt={1}>
          <Box bold>Armor integrity</Box>
          {s.armor.map((a) => (
            <Stack key={a.name}>
              <Stack.Item width="45%">{a.name}</Stack.Item>
              <Stack.Item grow>{a.integrity}</Stack.Item>
            </Stack>
          ))}
        </Box>
      )}
    </Section>
  );
};

const ShotLog = (props) => {
  const { act } = useBackend();
  const { lane } = props;
  return (
    <Section
      title="Shot log"
      buttons={
        <Button
          icon="trash"
          onClick={() => act('clear_log', { lane: lane.index })}
        >
          Clear
        </Button>
      }
    >
      {lane.log.length === 0 ? (
        <Box color="label">No shots yet.</Box>
      ) : (
        <Table>
          <Table.Row header>
            <Table.Cell>#</Table.Cell>
            <Table.Cell>Round</Table.Cell>
            <Table.Cell>Aim / hit</Table.Cell>
            <Table.Cell>Result</Table.Cell>
            <Table.Cell>Brute</Table.Cell>
            <Table.Cell>Burn</Table.Cell>
            <Table.Cell>Blood</Table.Cell>
            <Table.Cell>Organs</Table.Cell>
            <Table.Cell>Armor</Table.Cell>
          </Table.Row>
          {lane.log.map((shot) => (
            <Table.Row key={shot.shot}>
              <Table.Cell>{shot.shot}</Table.Cell>
              <Table.Cell>{shot.round}</Table.Cell>
              <Table.Cell>
                {shot.aimed} / {shot.hit}
              </Table.Cell>
              <Table.Cell bold color={resultColor[shot.result]}>
                {shot.result}
              </Table.Cell>
              <Table.Cell>{shot.brute ?? ''}</Table.Cell>
              <Table.Cell>{shot.burn ?? ''}</Table.Cell>
              <Table.Cell>{shot.blood ?? ''}</Table.Cell>
              <Table.Cell>{shot.organs}</Table.Cell>
              <Table.Cell>{shot.armor}</Table.Cell>
            </Table.Row>
          ))}
        </Table>
      )}
    </Section>
  );
};

export const MS13FiringRange = (props) => {
  const { act, data } = useBackend();
  const [tab, setTab] = useLocalState('lane', 0);
  const lane = data.lanes[tab];
  return (
    <Window width={900} height={720} title="Firing Range" theme="mojavesun">
      <Window.Content scrollable>
        <Section
          title="Range"
          buttons={
            data.built ? (
              <>
                {data.inside ? (
                  <Button icon="sign-out-alt" onClick={() => act('leave')}>
                    Leave
                  </Button>
                ) : (
                  <Button icon="sign-in-alt" onClick={() => act('enter')}>
                    Enter gallery
                  </Button>
                )}
                <Button icon="broom" onClick={() => act('sweep')}>
                  Sweep debris
                </Button>
                <Button icon="redo" onClick={() => act('reset_all')}>
                  Respawn all
                </Button>
                <Button
                  icon="crosshairs"
                  color="red"
                  onClick={() => act('fire_all')}
                >
                  Fire all lanes
                </Button>
                <Button.Confirm
                  icon="times"
                  color="bad"
                  onClick={() => act('close')}
                >
                  Close range
                </Button.Confirm>
              </>
            ) : (
              <Button icon="hammer" color="good" onClick={() => act('build')}>
                Build range
              </Button>
            )
          }
        >
          {data.built
            ? 'Three sealed lanes away from the map. Watch from the gallery behind the glass.'
            : 'Builds a sealed three-lane stage on reserved space, away from the map. Closing it deletes everything inside.'}
        </Section>
        {data.built && lane && (
          <>
            <Tabs>
              {data.lanes.map((l, i) => (
                <Tabs.Tab
                  key={l.index}
                  selected={tab === i}
                  onClick={() => setTab(i)}
                >
                  Lane {l.index}: {l.loadout}
                </Tabs.Tab>
              ))}
            </Tabs>
            <Stack mb={1}>
              <Stack.Item>
                <Button
                  icon="crosshairs"
                  color="red"
                  onClick={() => act('fire', { lane: lane.index })}
                >
                  Fire
                </Button>
              </Stack.Item>
              <Stack.Item>
                <Button
                  icon="heart"
                  onClick={() => act('heal', { lane: lane.index })}
                >
                  Heal dummy
                </Button>
              </Stack.Item>
              <Stack.Item>
                <Button
                  icon="redo"
                  onClick={() => act('respawn', { lane: lane.index })}
                >
                  Respawn dummy
                </Button>
              </Stack.Item>
            </Stack>
            <Stack>
              <Stack.Item grow basis={0}>
                <LaneSetup lane={lane} />
              </Stack.Item>
              <Stack.Item grow basis={0}>
                <LaneStatus lane={lane} />
              </Stack.Item>
            </Stack>
            <ShotLog lane={lane} />
          </>
        )}
      </Window.Content>
    </Window>
  );
};
