import { declension_ru } from 'common/l10n';
import { useState } from 'react';
import {
  Box,
  Button,
  Icon,
  Input,
  ProgressBar,
  Section,
  Stack,
} from 'tgui-core/components';
import { classes } from 'tgui-core/react';
import { createSearch } from 'tgui-core/string';
import { useBackend } from '../backend';
import { Countdown } from '../components';
import { Window } from '../layouts';
import { LogisticsButton } from './common/LogisticsButton';

// __DEFINES/construction.dm, L73
const MINERAL_MATERIAL_AMOUNT = 2000;

const MATERIAL_NAMES: Record<string, string> = {
  metal: 'Металл',
  glass: 'Стекло',
  silver: 'Серебро',
  gold: 'Золото',
  uranium: 'Уран',
  titanium: 'Титан',
  plasma: 'Плазма',
  diamond: 'Алмаз',
  bluespace: 'Блюспейс',
  bananium: 'Бананиум',
  tranquillite: 'Транквиллит',
  plastic: 'Пластик',
};

type ExosuitFabricatorData = {
  building: string | null;
  materials: Record<string, number>;
  capacity: number;
  queueDeficit: Record<string, number>;
  queue: QueueItem[];
  processingQueue: boolean;
  buildStart: number;
  buildEnd: number;
  worldTime: number;
  categories: string[];
  designs: DesignData[];
  syncing: boolean;
};

type DesignData = {
  name: string;
  desc: string;
  id: string;
  categories: string[];
  preview?: string;
  cost: Record<string, number>;
  time: number;
};

type QueueItem = {
  name: string;
  preview?: string;
  time: number;
  notEnough?: boolean;
};

export const ExosuitFabricator = () => {
  const { act, data } = useBackend<ExosuitFabricatorData>();
  const { categories, designs } = data;
  const [selectedCategory, setSelectedCategory] = useState(categories[0]);
  const [searchText, setSearchText] = useState('');
  const [showCosts, setShowCosts] = useState(false);
  const search = searchText.trim();
  const searcher = createSearch<DesignData>(
    search,
    ({ name, desc }) => `${name} ${desc ?? ''}`,
  );
  const filteredDesigns = designs.filter((design) =>
    search ? searcher(design) : design.categories.includes(selectedCategory),
  );

  return (
    <Window width={1100} height={640}>
      <Window.Content>
        <Stack fill vertical>
          <Stack.Item>
            <Materials />
          </Stack.Item>
          <Stack.Item grow>
            <Stack fill>
              <Stack.Item width="20%">
                <Section fill scrollable title="Категории">
                  {categories.map((category) => (
                    <Button
                      key={category}
                      fluid
                      className="Exofab__category"
                      color="transparent"
                      selected={!search && selectedCategory === category}
                      onClick={() => {
                        setSelectedCategory(category);
                        setSearchText('');
                      }}
                    >
                      {category}
                    </Button>
                  ))}
                </Section>
              </Stack.Item>
              <Stack.Item grow basis={0}>
                <Stack fill vertical>
                  <Stack.Item>
                    <Input
                      fluid
                      placeholder="Поиск по всем чертежам..."
                      value={searchText}
                      onChange={setSearchText}
                    />
                  </Stack.Item>
                  <Stack.Item grow>
                    <Section
                      fill
                      scrollable
                      title={search ? 'Результаты поиска' : selectedCategory}
                      buttons={
                        <>
                          <Button.Checkbox
                            checked={showCosts}
                            onClick={() => setShowCosts(!showCosts)}
                          >
                            Стоимость
                          </Button.Checkbox>
                          <Button
                            icon="plus"
                            tooltip="Добавить в очередь все чертежи категории"
                            disabled={!!search || filteredDesigns.length === 0}
                            onClick={() =>
                              act('queueall', { category: selectedCategory })
                            }
                          />
                        </>
                      }
                    >
                      {filteredDesigns.length === 0 ? (
                        <Box color="label">
                          {search ? 'Ничего не найдено.' : 'Нет чертежей.'}
                        </Box>
                      ) : (
                        filteredDesigns.map((design) => (
                          <Design
                            key={design.id}
                            design={design}
                            showCosts={showCosts}
                          />
                        ))
                      )}
                    </Section>
                  </Stack.Item>
                </Stack>
              </Stack.Item>
              <Stack.Item width="32%">
                <Queue />
              </Stack.Item>
            </Stack>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};

const Materials = () => {
  const { act, data } = useBackend<ExosuitFabricatorData>();
  const { materials, capacity, syncing } = data;
  const total = Object.values(materials).reduce(
    (sum, amount) => sum + amount,
    0,
  );
  return (
    <Section
      title="Материалы"
      buttons={
        <>
          <LogisticsButton />
          <Button
            disabled={syncing}
            iconSpin={syncing}
            icon="sync-alt"
            onClick={() => act('sync')}
          >
            {syncing ? 'Синхронизация...' : 'Синхронизация с сетью НИО'}
          </Button>
        </>
      }
    >
      <ProgressBar value={total} maxValue={capacity} mb={0.5} />
      <Stack align="center" wrap>
        {Object.keys(MATERIAL_NAMES)
          .filter((id) => materials[id] || id === 'metal' || id === 'glass')
          .map((id) => {
            const amount = materials[id] || 0;
            const sheets =
              Math.round((amount / MINERAL_MATERIAL_AMOUNT) * 10) / 10;
            return (
              <Stack.Item key={id}>
                <Button
                  color="transparent"
                  tooltip={`${MATERIAL_NAMES[id]}: ${amount.toLocaleString('ru-RU')} см³ (${sheets} лист${declension_ru(sheets, '', 'а', 'ов')})`}
                  disabled={amount < MINERAL_MATERIAL_AMOUNT}
                  onClick={() => act('withdraw', { id })}
                >
                  <MaterialAmount id={id} amount={amount} />
                </Button>
              </Stack.Item>
            );
          })}
      </Stack>
    </Section>
  );
};

const Design = (props: { design: DesignData; showCosts: boolean }) => {
  const { act, data } = useBackend<ExosuitFabricatorData>();
  const { design, showCosts } = props;
  const costs = Object.entries(design.cost);
  const canPrint =
    costs.length > 0 &&
    costs.every(([id, amount]) => (data.materials[id] || 0) >= amount);
  const time = design.time / 10;
  return (
    <Box mb={0.5}>
      <Stack align="center">
        <Stack.Item>
          <Button
            color="good"
            icon="play"
            tooltip="Напечатать"
            disabled={!canPrint || !!data.building}
            onClick={() => act('build', { id: design.id })}
          />
          <Button
            icon="plus-circle"
            tooltip="В очередь"
            onClick={() => act('queue', { id: design.id })}
          />
        </Stack.Item>
        <Stack.Item>
          <DesignPreview preview={design.preview} />
        </Stack.Item>
        <Stack.Item grow color={canPrint ? undefined : 'bad'}>
          {design.name}
        </Stack.Item>
        <Stack.Item>
          <Button
            icon="info-circle"
            tooltip={
              <>
                {time > 0
                  ? `Время печати: ${time} секунд${declension_ru(time, 'а', 'ы', '')}`
                  : 'Мгновенная печать'}
                {design.desc && <Box mt={0.5}>{design.desc}</Box>}
              </>
            }
            tooltipPosition="left"
          />
        </Stack.Item>
      </Stack>
      {showCosts && (
        <Stack wrap ml={2} mt={0.25}>
          {costs.map(([id, amount]) => (
            <Stack.Item key={id}>
              <MaterialAmount
                id={id}
                amount={amount}
                insufficient={(data.materials[id] || 0) < amount}
              />
            </Stack.Item>
          ))}
        </Stack>
      )}
    </Box>
  );
};

const Queue = () => {
  const { act, data } = useBackend<ExosuitFabricatorData>();
  const { building, buildStart, buildEnd, worldTime, queue, processingQueue } =
    data;
  const deficit = Object.entries(data.queueDeficit).filter(
    ([, amount]) => amount < 0,
  );
  const seconds = Math.floor(
    queue.reduce((total, item) => total + item.time, 0) / 10,
  );
  return (
    <Stack fill vertical>
      <Stack.Item grow>
        <Section
          fill
          scrollable
          title="Очередь"
          buttons={
            <>
              <Button
                selected={processingQueue}
                icon={processingQueue ? 'stop' : 'play'}
                onClick={() => act('process')}
              >
                {processingQueue ? 'Стоп' : 'Печать'}
              </Button>
              <Button.Confirm
                disabled={queue.length === 0}
                icon="eraser"
                tooltip="Очистить очередь"
                confirmContent="Очистить?"
                onClick={() => act('unqueueall')}
              />
            </>
          }
        >
          {queue.length === 0 && <Box color="label">Очередь печати пуста.</Box>}
          {queue.map((item, index) => (
            <Stack key={index} align="center">
              <Stack.Item>
                <DesignPreview preview={item.preview} />
              </Stack.Item>
              <Stack.Item grow color={item.notEnough ? 'bad' : undefined}>
                {index + 1}. {item.name}
              </Stack.Item>
              <Stack.Item>
                <Button
                  icon="arrow-up"
                  tooltip="Поднять"
                  disabled={index === 0}
                  onClick={() =>
                    act('queueswap', { from: index + 1, to: index })
                  }
                />
                <Button
                  icon="arrow-down"
                  tooltip="Опустить"
                  disabled={index === queue.length - 1}
                  onClick={() =>
                    act('queueswap', { from: index + 1, to: index + 2 })
                  }
                />
                <Button
                  icon="times"
                  color="bad"
                  tooltip="Убрать из очереди"
                  onClick={() => act('unqueue', { index: index + 1 })}
                />
              </Stack.Item>
            </Stack>
          ))}
        </Section>
      </Stack.Item>
      {(building || seconds > 0 || deficit.length > 0) && (
        <Stack.Item>
          <Section>
            {building && (
              <Box mb={1}>
                <Countdown
                  key={buildStart}
                  progressBar
                  timeStart={buildStart}
                  timeEnd={buildEnd}
                  currentTime={worldTime}
                >
                  <Icon spin name="cog" /> Печать: {building}
                </Countdown>
              </Box>
            )}
            {seconds > 0 && (
              <Box color="label">
                <Icon name="clock" /> Время печати: {Math.floor(seconds / 60)}{' '}
                мин {seconds % 60} сек
              </Box>
            )}
            {deficit.length > 0 && (
              <>
                <Box color="bad" bold mt={0.5}>
                  Недостаточно сырья для печати:
                </Box>
                <Stack wrap>
                  {deficit.map(([id, amount]) => (
                    <Stack.Item key={id}>
                      <MaterialAmount id={id} amount={-amount} insufficient />
                    </Stack.Item>
                  ))}
                </Stack>
              </>
            )}
          </Section>
        </Stack.Item>
      )}
    </Stack>
  );
};

const MaterialAmount = (props: {
  id: string;
  amount: number;
  insufficient?: boolean;
}) => {
  const { id, amount, insufficient } = props;
  return (
    <Box inline color={insufficient ? 'bad' : undefined}>
      <Box
        className={classes(['materials32x32', id])}
        verticalAlign="middle"
        mr={0.25}
      />
      {amount.toLocaleString('ru-RU')}
    </Box>
  );
};

const DesignPreview = (props: { preview?: string }) => (
  <Box className="Exofab__preview">
    {props.preview ? (
      <Box className={props.preview} />
    ) : (
      <Icon name="cube" color="label" />
    )}
  </Box>
);
