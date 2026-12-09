import type { CSSProperties } from 'react';
import { type BooleanLike, classes } from 'tgui-core/react';

import { useBackend } from '../backend';
import { OvermapFrame } from './overmap/OvermapChrome';
import { Gauge, Lamp, Switch } from './overmap/dash/Instruments';

type EngineInfo = {
  name: string;
  ref: string;
  on: BooleanLike;
  thrust: number;
  limit: number;
  status: string;
  heat: number;
  overheated: BooleanLike;
  overdrive: BooleanLike;
};

type OvermapEnginesData = {
  linked: BooleanLike;
  vessel_name: string;
  global_on: BooleanLike;
  global_limit: number;
  total_thrust: number;
  mass: number;
  accel: number;
  overdrive: BooleanLike;
  engines: EngineInfo[];
};

const HEAT_RED = 85;

const decimal = (value: number) => String(value).replace('.', ',');

/** Ползунок тяги в стиле приборной доски. */
const ThrottleBar = (props: {
  value: number;
  title: string;
  onChange: (value: number) => void;
}) => (
  <input
    type="range"
    className="Engines__throttle"
    min={0}
    max={100}
    step={5}
    value={props.value}
    title={props.title}
    style={{ '--fill': `${props.value}%` } as CSSProperties}
    onChange={(event) => props.onChange(Number(event.currentTarget.value))}
  />
);

const EngineCard = (props: { engine: EngineInfo }) => {
  const { act } = useBackend<OvermapEnginesData>();
  const { engine } = props;
  return (
    <div className={classes(['Engines__card', engine.overheated && 'is-hot'])}>
      <Gauge
        value={engine.heat}
        max={100}
        red={HEAT_RED}
        label="НАГРЕВ"
        marks={4}
        size={96}
      />
      <div className="Engines__cardBody">
        <b>{engine.name}</b>
        <small>
          {engine.overheated ? 'ПЕРЕГРЕВ' : engine.status}
          {engine.overdrive ? ' · форсаж' : ''}
        </small>
        <div className="Engines__read">
          <span>тяга {engine.thrust}</span>
          <span>лимит {engine.limit}%</span>
        </div>
        <ThrottleBar
          value={engine.limit}
          title="Лимит тяги установки"
          onChange={(value) => act('set_engine_limit', { ref: engine.ref, value })}
        />
      </div>
      <Switch
        label="ПУСК"
        on={engine.on}
        onClick={() => act('toggle_engine', { ref: engine.ref })}
      />
    </div>
  );
};

export const OvermapEngines = () => {
  const { act, data } = useBackend<OvermapEnginesData>();
  const { engines = [], mass = 0, accel = 0, global_limit = 0 } = data;
  const hottest = engines.reduce((top, engine) => Math.max(top, engine.heat), 0);
  const overheated = engines.some((engine) => !!engine.overheated);
  return (
    <OvermapFrame
      title={`Пульт двигателей${data.vessel_name ? ` — ${data.vessel_name}` : ''}`}
      width={760}
      height={560}
      linked={data.linked}
      onRelink={() => act('relink')}
    >
      <div className="Bridge Dash Engines">
        <div className="Dash__header">
          <div className="Dash__nameplate">
            <i className="Dash__screw" />
            <b>ДВИГАТЕЛИ</b>
            <small>{data.vessel_name || '—'}</small>
            <i className="Dash__screw" />
          </div>
          <div
            className={classes(['Dash__lcd', overheated && 'Dash__lcd--warn'])}
          >
            <span className="Dash__lcdText">
              {overheated
                ? 'Перегрев: установка остывает'
                : `Тяга ${data.total_thrust} · масса ${mass} т · ускорение ${decimal(accel)}`}
            </span>
          </div>
          <div className="Dash__lamps Comms__lamps">
            <Lamp label="ПИТАНИЕ" tone="green" on={data.global_on} />
            <Lamp label="ФОРСАЖ" tone="amber" on={data.overdrive} />
            <Lamp label="ПЕРЕГРЕВ" tone="red" on={overheated} blink />
            <Lamp label="ОТКАЗ" tone="red" on={!engines.length} />
          </div>
        </div>
        <div className="Engines__body">
          <div className="Engines__master">
            <div className="Dash__plateTitle">ОБЩИЙ БЛОК</div>
            <Gauge
              className="Dash__gauge--main"
              value={global_limit}
              max={100}
              label="ЛИМИТ"
              unit="%"
              readout={`${global_limit}%`}
              size={170}
            />
            <ThrottleBar
              value={global_limit}
              title="Общий лимит тяги"
              onChange={(value) => act('set_global_limit', { value })}
            />
            <div className="Engines__switches">
              <Switch
                label="ВСЕ"
                on={data.global_on}
                title="Запустить или заглушить все установки"
                onClick={() => act('global_toggle')}
              />
              <Switch
                label="ФОРСАЖ"
                on={data.overdrive}
                title="Тяга ×1,5; двигатели греются и могут заглохнуть"
                onClick={() => act('toggle_overdrive')}
              />
            </div>
            <div className="Engines__read">
              <span>установок {engines.length}</span>
              <span>макс. нагрев {hottest}°</span>
            </div>
          </div>
          <div className="Engines__list">
            {engines.map((engine) => (
              <EngineCard key={engine.ref} engine={engine} />
            ))}
            {!engines.length && (
              <div className="Bridge__empty">Двигатели не найдены.</div>
            )}
          </div>
        </div>
      </div>
    </OvermapFrame>
  );
};
