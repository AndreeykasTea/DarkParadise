import { useEffect, useRef, useState } from 'react';
import { globalEvents } from 'tgui-core/events';
import {
  acquireHotKey,
  listenForKeyEvents,
  releaseHotKey,
} from 'tgui-core/hotkeys';
import {
  KEY_1,
  KEY_2,
  KEY_3,
  KEY_4,
  KEY_B,
  KEY_C,
  KEY_ESCAPE,
  KEY_F,
  KEY_G,
  KEY_H,
  KEY_P,
  KEY_R,
  KEY_SHIFT,
  KEY_SPACE,
  KEY_T,
  KEY_V,
  KEY_Z,
} from 'tgui-core/keycodes';
import { classes } from 'tgui-core/react';

import { OvermapFrame } from '../OvermapChrome';
import {
  type HazardField,
  OvermapRadar,
  type RadarContact,
  type RadarProjectile,
} from '../OvermapRadar';
import { decimal, degrees, throttleIndex } from './bridgeMath';
import { CommsDeck } from './CommsDeck';
import {
  currentGear,
  EnginePanel,
  Gearbox,
  holdAngle,
  setThrottle,
  ThrottleLever,
  toggleHold,
} from './Controls';
import { DockDeck } from './DockDeck';
import { ContactsCorner, SelectedCorner, ViewCorner } from './HudCorners';
import {
  Compass,
  Drums,
  Gauge,
  GuardedButton,
  Lamp,
  Switch,
} from './Instruments';
import { NavDeck } from './NavDeck';
import { BridgeProvider, Btn, Kbd, useBridge } from './parts';
import {
  actionAvailable,
  POST_ACTIONS,
  resolveSelection,
  runAction,
  visibleObjects,
} from './selection';
import { salvoParams, TacDeck } from './TacDeck';
import type { HelmData, Post, Selection, Weapon } from './types';

const DOUBLE_CLICK = 400;
const POINT_SLOP = 0.02;
const BRIDGE_KEYS = [
  KEY_1,
  KEY_2,
  KEY_3,
  KEY_4,
  KEY_R,
  KEY_F,
  KEY_V,
  KEY_B,
  KEY_C,
  KEY_Z,
  KEY_P,
  KEY_T,
  KEY_G,
  KEY_H,
];
const POST_KEYS: Record<number, Post> = {
  [KEY_1]: 'nav',
  [KEY_2]: 'tac',
  [KEY_3]: 'dock',
  [KEY_4]: 'comms',
};
const TARGET_KINDS = ['unknown', 'shuttle', 'pod'];
const NO_CONTACTS: RadarContact[] = [];
const NO_DRIFTERS: number[][] = [];
const NO_PROJECTILES: RadarProjectile[] = [];
const NO_FIELDS: HazardField[] = [];
const NO_ARCS: Weapon[] = [];

const useBridgeKeys = (onKey: (code: number) => void) => {
  const handler = useRef(onKey);
  handler.current = onKey;
  useEffect(() => {
    const held: Record<string, boolean> = {};
    const relay = (name: string, down: boolean) => {
      if (!!held[name] === down) {
        return;
      }
      held[name] = down;
      Byond.command(`${down ? 'KeyDown' : 'KeyUp'} "${name}" 0 0 0 0`);
    };
    const releaseAll = () => {
      relay('Space', false);
      relay('Shift', false);
    };
    for (const code of BRIDGE_KEYS) {
      acquireHotKey(code);
    }
    const stop = listenForKeyEvents((key) => {
      if (key.code === KEY_SPACE) {
        relay('Space', key.isDown());
        return;
      }
      if (key.code === KEY_SHIFT) {
        relay('Shift', key.isDown());
        return;
      }
      if (!key.isDown() || key.repeat || key.ctrl || key.alt) {
        return;
      }
      handler.current(key.code);
    });
    globalEvents.on('window-blur', releaseAll);
    return () => {
      stop();
      globalEvents.off('window-blur', releaseAll);
      releaseAll();
      for (const code of BRIDGE_KEYS) {
        releaseHotKey(code);
      }
    };
  }, []);
};

const BridgeRadar = (props: {
  radius: number;
  onZoom: (radius: number) => void;
  follow: boolean;
}) => {
  const {
    act,
    data,
    post,
    selection,
    setSelection,
    marking,
    setMarking,
    flightLocked,
    armed,
    jumping,
  } = useBridge();
  const lastClick = useRef({ key: '', time: 0, x: 0, y: 0 });
  const isDouble = (key: string, x = 0, y = 0) => {
    const now = Date.now();
    const last = lastClick.current;
    const span = (data.cell_span || 100) * POINT_SLOP * (props.radius / 10);
    const same =
      last.key === key &&
      now - last.time < DOUBLE_CLICK &&
      Math.hypot(x - last.x, y - last.y) <= span;
    lastClick.current = { key: same ? '' : key, time: now, x, y };
    return same;
  };
  const runDefault = (next: Selection) => {
    const resolved = resolveSelection(data, next);
    const action = POST_ACTIONS[post][0];
    if (
      resolved &&
      actionAvailable(action, resolved, flightLocked) &&
      (!data.gunner || action === 'lock')
    ) {
      runAction(act, action, resolved);
    }
  };
  if (jumping) {
    return (
      <div className="Bridge__jump">
        ПРЫЖОК
        <small>сигнал вернётся по выходе из гиперпространства</small>
      </div>
    );
  }
  return (
    <OvermapRadar
      bare
      aimOnClick={false}
      showSelf={!!data.station_ship}
      outlines={data.radar_outlines}
      locked={!!data.radar_locked}
      tick={data.radar_tick}
      epoch={data.radar_epoch}
      peels={data.radar_peels}
      scatter={data.radar_scatter}
      dockTargets={data.radar_docks}
      dockPreview={data.dock_preview}
      selectedId={
        selection?.kind === 'object' || selection?.kind === 'dock'
          ? selection.id
          : undefined
      }
      onClear={() => {
        setSelection(null);
        setMarking(false);
      }}
      onSelectDock={(id) => {
        const next: Selection = { kind: 'dock', id };
        if (isDouble(`dock-${id}`)) {
          runDefault(next);
        }
        setSelection(next);
      }}
      onSelectObject={(id) => {
        const next: Selection = { kind: 'object', id };
        if (isDouble(`object-${id}`)) {
          runDefault(next);
        }
        setSelection(next);
      }}
      onSelectPoint={(x, y, ctrl, shift) => {
        if (shift && post === 'nav' && !data.gunner) {
          if (!flightLocked) {
            act('route_point', { x, y });
          }
          return;
        }
        if (post === 'tac') {
          if (ctrl && armed.length) {
            act('radar_point', { x, y });
            return;
          }
          setSelection({ kind: 'point', x, y });
          return;
        }
        if (post !== 'nav' || data.gunner) {
          return;
        }
        if (marking) {
          setMarking(false);
          setSelection({ kind: 'point', x, y });
          if (!flightLocked) {
            act('nav_point', { x, y });
          }
          return;
        }
        if (isDouble('point', x, y) && !flightLocked) {
          act('nav_point', { x, y });
        }
        setSelection({ kind: 'point', x, y });
      }}
      shapes={data.radar_shapes || {}}
      contacts={data.radar || NO_CONTACTS}
      drifters={data.radar_drifters || NO_DRIFTERS}
      projectiles={data.radar_projectiles || NO_PROJECTILES}
      weaponArcs={post === 'tac' ? armed : NO_ARCS}
      facing={data.facing || 0}
      terrain={data.radar_terrain}
      world={data.radar_world}
      objects={data.objects}
      self={data.self_pos}
      sectorSize={data.sector_size}
      borderCells={data.border_cells}
      cellSpan={data.cell_span}
      sectorId={data.sector_id}
      galaxy={data.galaxy}
      noGalaxy
      radius={props.radius}
      onZoom={props.onZoom}
      onReach={(reach) => {
        if (reach !== data.radar_reach) {
          act('helm_radar_reach', { reach });
        }
      }}
      followHeading={props.follow}
      dest={data.dest}
      route={data.route}
      hazardFields={data.hazard_fields || NO_FIELDS}
      lockedTarget={data.fire_target?.id}
      velocity={
        data.velocity_heading === null || data.velocity_heading === undefined
          ? undefined
          : [
              Math.sin((data.velocity_heading * Math.PI) / 180) * data.speed,
              Math.cos((data.velocity_heading * Math.PI) / 180) * data.speed,
            ]
      }
      stopDistance={(data.brake_distance || 0) * (data.cell_span || 0)}
    />
  );
};

const RouteLock = () => {
  const { act, data } = useBridge();
  const routes = data.programmed_routes || [];
  return (
    <div className="Bridge__lock">
      <div className="Bridge__lockPanel">
        <div className="Bridge__cap">РУЧНОЕ УПРАВЛЕНИЕ ЗАБЛОКИРОВАНО</div>
        <div className="Bridge__muted">
          Шаттл летает только по маршрутам поставщика.
        </div>
        {!!data.programmed_has_routes && (
          <div className="Bridge__stack">
            {routes.map((route) => (
              <Btn
                key={route.id}
                on={data.programmed_selected === route.id}
                disabled={data.programmed_busy}
                onClick={() => act('select_programmed', { id: route.id })}
              >
                {route.name}
              </Btn>
            ))}
            {data.programmed_busy ? (
              <div className="Bridge__muted">
                {data.programmed_windup
                  ? `Отправление через ${data.programmed_windup} с`
                  : `В пути, ${data.programmed_eta || ''}`}
              </div>
            ) : (
              <Btn
                on
                disabled={!routes.length || !data.programmed_selected}
                onClick={() =>
                  act('execute_programmed', { id: data.programmed_selected })
                }
              >
                ОТПРАВИТЬ
              </Btn>
            )}
          </div>
        )}
      </div>
    </div>
  );
};

const DRAWERS: { post: Post; title: string; key: string }[] = [
  { post: 'nav', title: 'МАРШРУТ', key: '1' },
  { post: 'tac', title: 'ОГОНЬ', key: '2' },
  { post: 'dock', title: 'СТЫКОВКА', key: '3' },
  { post: 'comms', title: 'СВЯЗЬ', key: '4' },
];

const HEAT_LIMIT = 120;
const HEAT_RED = 85;
const NOTICE_FADE = 20;

const NEBULA_LABELS: Record<string, string> = {
  nebula: 'пыль',
  nebula_ion: 'ионы',
  nebula_plasma: 'плазма',
  nebula_cold: 'холод',
};

const phaseText = (data: HelmData) => {
  switch (data.phase) {
    case 'route':
      return 'по маршруту';
    case 'relay':
      return 'прыжок';
    case 'docked':
      return 'пристыкован';
    case 'transit':
      return 'гиперпространство';
    default:
      if (data.dock_aligning) {
        return 'стыковка';
      }
      return data.local_space ? 'у объекта' : 'в полёте';
  }
};

/** Строка ЖКИ над приборами: свежее сообщение, иначе состояние автопилота. */
const Ticker = () => {
  const { data } = useBridge();
  const notice = data.notice;
  let tone = 'quiet';
  let tag = '';
  let text = 'Мостик на связи';
  if (notice && notice.age < NOTICE_FADE) {
    tone = notice.tone || 'info';
    tag = notice.origin || 'МОСТИК';
    text = notice.text;
  } else if (!data.can_steer && data.thrust_hint) {
    tone = 'warn';
    tag = 'ДВИГАТЕЛИ';
    text = data.thrust_hint;
  } else if (data.autopilot && data.autopilot_status) {
    tag = 'АВТОПИЛОТ';
    text = data.eta
      ? `${data.autopilot_status} · ${Math.floor(data.eta / 60)}:${String(data.eta % 60).padStart(2, '0')}`
      : data.autopilot_status;
  }
  return (
    <div className={classes(['Dash__lcd', `Dash__lcd--${tone}`])}>
      {!!tag && <span className="Dash__lcdTag">{tag}</span>}
      <span className="Dash__lcdText">{text}</span>
    </div>
  );
};

const LampRow = (props: { onEngines: () => void }) => {
  const { data, post } = useBridge();
  const working = data.engines.filter((engine) => engine.on).length;
  const transmitting = data.transponder
    ? data.transponder.broadcasting
    : data.broadcasting;
  const engineTone =
    !data.engines.length || !working
      ? 'red'
      : working < data.engines.length
        ? 'amber'
        : 'green';
  return (
    <div className="Dash__lamps">
      <Lamp
        label="ДВИГ"
        tone={engineTone}
        on
        title={`Двигатели: ${working} из ${data.engines.length}. Нажмите, чтобы открыть список.`}
        onClick={props.onEngines}
      />
      <Lamp label="ЩИТ" tone="blue" on={data.shield?.active} />
      <Lamp label="АВТО" tone="green" on={data.autopilot} />
      <Lamp
        label="СТЫК"
        tone={data.phase === 'docked' ? 'green' : 'amber'}
        on={data.phase === 'docked' || data.dock_aligning}
        blink={data.dock_aligning}
      />
      <Lamp
        label="ГРАНИЦА"
        tone="amber"
        on={(data.border_depth || 0) > 0.05}
        blink={(data.border_depth || 0) > 0.5}
        title="Корабль у края системы: дальше пространство тормозит"
      />
      <Lamp
        label="ТУМАН"
        tone={data.nebula?.flavour === 'nebula_ion' ? 'red' : 'amber'}
        on={!!data.nebula}
        blink={data.nebula?.flavour === 'nebula_ion' && data.nebula.density > 0.6}
        title={
          data.nebula
            ? `${data.nebula.name}: ${NEBULA_LABELS[data.nebula.flavour] || ''}, ${Math.round(data.nebula.density * 100)} %`
            : 'Вне туманностей'
        }
      />
      <Lamp label="ТОРМОЗ" tone="red" on={data.held_brake} />
      <Lamp label="ФОРСАЖ" tone="red" on={data.overdrive} blink={data.overdrive} />
      <Lamp label="ЭФИР" tone="green" on={transmitting} />
      <Lamp label="SOS" tone="red" on={data.distress} blink={data.distress} />
      <Lamp label="ЗАХВАТ" tone="red" on={!!data.fire_target} blink={post === 'tac' && !!data.fire_target} />
    </div>
  );
};

/** Левый щиток: спидометр, малые приборы, курсоуказатель. */
const Cluster = () => {
  const { data } = useBridge();
  const maxCruise = Math.max(data.max_cruise || 0, 1);
  const top = Math.ceil((maxCruise * 1.5) / 10) * 10;
  const hottest = Math.max(0, ...data.engines.map((engine) => engine.heat || 0));
  const shield = data.shield;
  const turnLimit = Math.max(data.turn_rate || 0, 1);
  return (
    <div className="Dash__cluster">
      <Gauge
        size={214}
        value={data.speed || 0}
        max={top}
        marks={7}
        minor={4}
        red={maxCruise}
        bug={data.held_brake ? 0 : data.cruise}
        label="СКОРОСТЬ"
        unit="м/с"
        readout={decimal(data.speed || 0)}
        className="Dash__gauge--main"
      />
      <div className="Dash__minis">
        <Gauge
          size={78}
          value={data.spin || 0}
          min={-turnLimit}
          max={turnLimit}
          marks={3}
          minor={3}
          sweep={160}
          digits={1}
          label="ПОВОРОТ"
        />
        <Gauge
          size={78}
          value={hottest}
          max={HEAT_LIMIT}
          marks={4}
          minor={3}
          sweep={160}
          red={HEAT_RED}
          label="НАГРЕВ"
        />
        <Gauge
          size={78}
          value={shield && shield.capacity > 0 ? (shield.charge / shield.capacity) * 100 : 0}
          max={100}
          marks={3}
          minor={4}
          sweep={160}
          label="ЩИТ"
          className="Dash__gauge--shield"
        />
      </div>
      <div className="Dash__compassRow">
        <Compass
          size={146}
          nose={data.nose ?? data.facing}
          vector={data.velocity_heading}
          hold={holdAngle(data)}
        />
        <div className="Dash__compassText">
          <small>КУРС</small>
          <b>{degrees(data.nose ?? data.facing)}</b>
          <small>ВЕКТОР</small>
          <b className="Dash__amber">{degrees(data.velocity_heading)}</b>
          <small>ТОРМ. ПУТЬ</small>
          <b>{decimal(data.brake_distance || 0)} кл</b>
        </div>
      </div>
    </div>
  );
};

/** Нижний левый щиток: барабаны координат и пути, тумблеры, кнопка бедствия. */
const SwitchPanel = () => {
  const { act, data, flightLocked } = useBridge();
  const pos = data.self_pos || [data.x || 0, data.y || 0];
  const transmitting = data.transponder
    ? data.transponder.broadcasting
    : data.broadcasting;
  return (
    <div className="Dash__switchPanel">
      <div className="Dash__odos">
        <Drums label="X" value={pos[0]} whole={3} decimals={1} />
        <Drums label="Y" value={pos[1]} whole={3} decimals={1} />
        <Drums label="ПУТЬ" value={data.odometer || 0} whole={5} decimals={1} />
      </div>
      <div className="Dash__switches">
        <Switch
          label="ЭФИР"
          on={transmitting}
          disabled={!data.transponder || !!data.gunner}
          title="Транспондер в эфире: корабль виден другим"
          onClick={() => act('transponder', { op: 'toggle_broadcast' })}
        />
        <Switch
          label="ЩИТЫ"
          on={data.shield?.active}
          disabled={!data.shield}
          onClick={() => act('toggle_shields')}
        />
        <Switch
          label="ДРЕЙФ"
          on={data.drift_assist}
          disabled={flightLocked}
          title="Гашение дрейфа без пилота (Z)"
          onClick={() => act('toggle_drift_assist')}
        />
        <Switch
          label="ОБХОД"
          on={data.avoid_hazards}
          disabled={flightLocked}
          title="Автопилот прокладывает маршрут в обход туманностей и опасных зон"
          onClick={() => act('toggle_avoid')}
        />
        <Switch
          label="КУРС"
          on={data.heading_hold === 'current'}
          disabled={flightLocked || !data.can_turn}
          title="Удерживать текущий курс (C)"
          onClick={() => toggleHold(act, data, 'current')}
        />
        <GuardedButton
          label={data.distress ? 'СНЯТЬ SOS' : 'SOS'}
          armed={data.distress}
          disabled={!data.transponder || !!data.gunner}
          title="Откиньте крышку и удерживайте, чтобы подать или снять сигнал бедствия"
          onHold={() => act('transponder', { op: 'toggle_distress' })}
        />
      </div>
    </div>
  );
};

const Drawer = () => {
  const { data, post, posts, setPost, jumping, routeLocked } = useBridge();
  const visible = data.gunner
    ? DRAWERS.filter((drawer) => drawer.post === 'tac')
    : DRAWERS;
  return (
    <div className="Dash__drawer">
      <div className="Dash__tabs">
        {visible.map((drawer) => (
          <button
            key={drawer.post}
            type="button"
            disabled={jumping || !posts.includes(drawer.post)}
            className={classes([
              'Dash__tab',
              `Dash__tab--${drawer.post}`,
              post === drawer.post && 'Dash__tab--on',
            ])}
            onClick={() => setPost(drawer.post)}
          >
            {drawer.title}
            <Kbd>{drawer.key}</Kbd>
          </button>
        ))}
      </div>
      <div
        className={classes([
          'Dash__screen',
          routeLocked && post !== 'tac' && 'Dash__screen--off',
        ])}
      >
        {post === 'nav' && <NavDeck />}
        {post === 'tac' && <TacDeck />}
        {post === 'dock' && <DockDeck />}
        {post === 'comms' && <CommsDeck />}
      </div>
    </div>
  );
};

export const Dash = () => (
  <BridgeProvider>
    <DashBody />
  </BridgeProvider>
);

const DashBody = () => {
  const {
    act,
    data,
    post,
    posts,
    setPost,
    selection,
    setSelection,
    setMarking,
    jumping,
    routeLocked,
    flightLocked,
    otherPilot,
    radius,
    setRadius,
    follow,
    setFollow,
  } = useBridge();
  const [enginesOpen, setEnginesOpen] = useState(false);
  useBridgeKeys((code) => {
    if (code === KEY_ESCAPE) {
      setSelection(null);
      setMarking(false);
      return;
    }
    if (POST_KEYS[code]) {
      if (!data.gunner && !jumping && posts.includes(POST_KEYS[code])) {
        setPost(POST_KEYS[code]);
      }
      return;
    }
    if (code === KEY_T) {
      const targets = visibleObjects(data).filter(
        ({ object }) => object.id && TARGET_KINDS.includes(object.kind),
      );
      if (!targets.length) {
        return;
      }
      const current = targets.findIndex(
        ({ object }) =>
          selection?.kind === 'object' && object.id === selection.id,
      );
      const next = targets[(current + 1) % targets.length].object;
      setSelection({ kind: 'object', id: next.id! });
      if (post === 'tac') {
        act('lock_target', { id: next.id });
      }
      return;
    }
    if (code === KEY_G) {
      act('fire_salvo', salvoParams(selection));
      return;
    }
    if (code === KEY_H) {
      act('toggle_free_fire');
      return;
    }
    if (flightLocked) {
      return;
    }
    switch (code) {
      case KEY_R:
      case KEY_F:
        if (data.max_cruise) {
          setThrottle(
            act,
            data.max_cruise,
            Math.max(
              0,
              Math.min(4, throttleIndex(data) + (code === KEY_R ? 1 : -1)),
            ),
          );
        }
        return;
      case KEY_V:
        toggleHold(act, data, 'prograde');
        return;
      case KEY_B:
        toggleHold(act, data, 'retrograde');
        return;
      case KEY_C:
        toggleHold(act, data, 'current');
        return;
      case KEY_Z:
        act('toggle_drift_assist');
        return;
      case KEY_P:
        if (data.dest || data.autopilot) {
          act('toggle_autopilot');
        }
        return;
    }
  });
  const title = data.vessel_name
    ? `${data.gunner ? 'Пульт наводчика' : 'Пульт пилота'} — ${data.vessel_name}`
    : data.gunner
      ? 'Пульт наводчика'
      : 'Пульт пилота';
  return (
    <OvermapFrame
      title={title}
      width={1240}
      height={900}
      linked={data.linked}
      onRelink={() => act('relink')}
    >
      <div
        className={classes([
          'Bridge',
          'Dash',
          `Bridge--${post}`,
          `Dash--${currentGear(data)}`,
          data.gunner && 'Dash--gunner',
        ])}
      >
        <div className="Dash__header">
          <div className="Dash__nameplate">
            <i className="Dash__screw" />
            <b>{(data.vessel_name || '').toUpperCase()}</b>
            <small>
              {data.sector_name || '—'} · {phaseText(data)}
            </small>
            <i className="Dash__screw" />
          </div>
          <Ticker />
          <LampRow onEngines={() => setEnginesOpen(!enginesOpen)} />
          {enginesOpen && <EnginePanel onClose={() => setEnginesOpen(false)} />}
        </div>
        <div className="Dash__middle">
          {!data.gunner && <Cluster />}
          <div className="Dash__crt">
            <div className="Dash__crtGlass">
              <BridgeRadar radius={radius} onZoom={setRadius} follow={follow} />
            </div>
            {!jumping && (
              <ViewCorner
                radius={radius}
                onZoom={setRadius}
                follow={follow}
                onFollow={setFollow}
              />
            )}
            <SelectedCorner />
            <ContactsCorner />
            {otherPilot && (
              <div className="Dash__crtNote">
                За штурвалом: <b>{data.pilot_name}</b>
              </div>
            )}
            {!data.gunner &&
              !otherPilot &&
              !data.piloting &&
              !data.is_pod &&
              data.phase === 'flight' && (
                <div className="Dash__crtNote">
                  Подойдите к консоли вплотную, чтобы вести корабль.
                </div>
              )}
            {routeLocked && <RouteLock />}
          </div>
          {!data.gunner && (
            <div className="Dash__controls">
              <Gearbox />
              <ThrottleLever />
            </div>
          )}
        </div>
        <div className={classes(['Dash__bottom', jumping && 'Dash__bottom--locked'])}>
          {!data.gunner && <SwitchPanel />}
          <Drawer />
        </div>
      </div>
    </OvermapFrame>
  );
};
