import { useEffect, useRef, useState } from 'react';
import { Icon } from 'tgui-core/components';
import { classes } from 'tgui-core/react';

import { usePanelMemory } from '../usePanelMemory';
import { THROTTLE_STEPS } from './bridgeMath';
import { Calibration } from './Calibration';
import { Kbd, useBridge } from './parts';
import { resolveSelection, runAction } from './selection';
import type { HelmData } from './types';

type Act = (action: string, params?: Record<string, unknown>) => void;

export const setThrottle = (act: Act, maxCruise: number, index: number) => {
  if (index <= 0) {
    act('full_stop');
    return;
  }
  const step = THROTTLE_STEPS[Math.min(index, THROTTLE_STEPS.length - 1)];
  act('set_cruise', { value: Math.round(maxCruise * step[1]) });
};

export const toggleHold = (
  act: Act,
  data: HelmData,
  mode: NonNullable<HelmData['heading_hold']>,
) => act('heading_hold', { mode: data.heading_hold === mode ? null : mode });

export const holdAngle = (data: HelmData) => {
  switch (data.heading_hold) {
    case 'current':
      return data.hold_angle ?? null;
    case 'prograde':
      return data.velocity_heading ?? null;
    case 'retrograde':
      return data.velocity_heading === null ||
        data.velocity_heading === undefined
        ? null
        : data.velocity_heading + 180;
    default:
      return null;
  }
};

// ——— Режимы полёта ———

type Gear = 'manual' | 'auto' | 'orbit' | 'brake' | 'hold' | 'follow';

const GEARS: { id: Gear; label: string; icon: string; title: string }[] = [
  { id: 'manual', label: 'РУЧНОЙ', icon: 'gamepad', title: 'Ручное управление' },
  { id: 'auto', label: 'АВТО', icon: 'route', title: 'Автопилот к цели' },
  { id: 'orbit', label: 'ОРБИТА', icon: 'globe', title: 'Облёт объекта' },
  { id: 'brake', label: 'ТОРМОЗ', icon: 'hand', title: 'Полная остановка' },
  { id: 'hold', label: 'УДЕРЖ.', icon: 'anchor', title: 'Удержание точки' },
  {
    id: 'follow',
    label: 'СОПРОВ.',
    icon: 'crosshairs',
    title: 'Сопровождение корабля',
  },
];

export const currentGear = (data: HelmData): Gear => {
  if (data.held_brake) {
    return 'brake';
  }
  if (!data.autopilot) {
    return 'manual';
  }
  switch (data.autopilot_mode) {
    case 'hold':
      return 'hold';
    case 'orbit':
      return 'orbit';
    case 'follow':
      return 'follow';
    default:
      return 'auto';
  }
};

export const ModeStrip = () => {
  const { act, data, selection, flightLocked } = useBridge();
  const gear = currentGear(data);
  const resolved = resolveSelection(data, selection);
  const entity =
    !!resolved?.object &&
    ['shuttle', 'pod', 'station'].includes(resolved.object.kind);
  const why = (id: Gear): string | null => {
    if (flightLocked) {
      return 'управление недоступно';
    }
    switch (id) {
      case 'auto':
        return resolved || data.dest ? null : 'выберите точку или объект';
      case 'orbit':
        return resolved?.object ? null : 'выберите объект на радаре';
      case 'follow':
        return entity ? null : 'выберите корабль из базы';
      default:
        return null;
    }
  };
  const shift = (id: Gear) => {
    if (why(id)) {
      return;
    }
    switch (id) {
      case 'manual':
        if (data.autopilot) {
          act('toggle_autopilot');
        }
        if (data.held_brake) {
          act('set_cruise', { value: data.cruise || 1 });
        }
        return;
      case 'brake':
        act('full_stop');
        return;
      case 'hold':
        act('autopilot_hold');
        return;
      case 'orbit':
        act('autopilot_orbit', {
          id: resolved!.object!.id,
          radius: data.orbit_radius,
        });
        return;
      case 'follow':
        act('nav_dest', {
          id: resolved!.object!.id,
          x: resolved!.object!.x,
          y: resolved!.object!.y,
          name: resolved!.object!.name,
          follow: 1,
          engage: 1,
        });
        return;
      case 'auto':
        if (resolved && !resolved.dockId) {
          runAction(act, 'course', resolved, true);
        } else if (!data.autopilot) {
          act('toggle_autopilot');
        }
    }
  };
  return (
    <div className="Dash__modes">
      {GEARS.map((entry) => {
        const blocked = why(entry.id);
        return (
          <button
            key={entry.id}
            type="button"
            title={blocked ? `${entry.title}: ${blocked}` : entry.title}
            className={classes([
              'Dash__modeKey',
              `Dash__modeKey--${entry.id}`,
              entry.id === gear && 'Dash__modeKey--on',
              blocked && 'Dash__modeKey--blocked',
            ])}
            onClick={() => shift(entry.id)}
          >
            <Icon name={entry.icon} />
            {entry.label}
          </button>
        );
      })}
    </div>
  );
};

// ——— Мини-штурвал: крен поворачивает нос, «от себя» и «на себя» — ход ———

/** Ход мыши до упора, пикселей. */
const YOKE_REACH = 74;
const YOKE_ROLL = 46;
const YOKE_SEND = 120;
/** Каждый какой шаг отправки повторять даже без изменений: сервер отпускает штурвал сам. */
const YOKE_REPEAT = 4;
const YOKE_TICKS = [-46, -30, -15, 0, 15, 30, 46];
const YOKE_REST: [number, number] = [0, 0];

const yokeAxis = (pixels: number) => {
  const part = Math.max(-1, Math.min(1, pixels / YOKE_REACH));
  return Math.round(part * 20) / 20;
};

const GEAR_NOTES: Record<Gear, string> = {
  manual: 'ручное управление',
  auto: 'автопилот',
  orbit: 'облёт объекта',
  brake: 'полная остановка',
  hold: 'удержание точки',
  follow: 'сопровождение',
};

export const Yoke = () => {
  const { act, data, flightLocked } = useBridge();
  const [drag, setDrag] = useState<[number, number] | null>(null);
  const [tuning, setTuning] = usePanelMemory('calibration', false);
  const release = useRef<(() => void) | null>(null);
  useEffect(() => () => release.current?.(), []);
  const begin = (event: React.MouseEvent) => {
    if (flightLocked || event.button !== 0) {
      return;
    }
    event.preventDefault();
    const from = [event.clientX, event.clientY];
    let wanted = YOKE_REST;
    let sent = '';
    let beat = 0;
    const timer = setInterval(() => {
      const key = wanted.join();
      beat = (beat + 1) % YOKE_REPEAT;
      if (key !== sent || (!beat && wanted !== YOKE_REST)) {
        sent = key;
        act('yoke', { turn: wanted[0], push: wanted[1] });
      }
    }, YOKE_SEND);
    const move = (moveEvent: MouseEvent) => {
      wanted = [
        yokeAxis(moveEvent.clientX - from[0]),
        yokeAxis(from[1] - moveEvent.clientY),
      ];
      setDrag(wanted);
    };
    const stop = () => {
      clearInterval(timer);
      window.removeEventListener('mousemove', move);
      window.removeEventListener('mouseup', stop);
      window.removeEventListener('blur', stop);
      release.current = null;
      setDrag(null);
      act('yoke', { turn: 0, push: 0 });
    };
    release.current?.();
    release.current = stop;
    window.addEventListener('mousemove', move);
    window.addEventListener('mouseup', stop);
    window.addEventListener('blur', stop);
    setDrag(YOKE_REST);
  };
  if (tuning && data.calibration) {
    return <Calibration onClose={() => setTuning(false)} />;
  }
  const strafe = !!data.calibration?.yoke_strafe;
  const [turn, push] = drag || data.yoke || YOKE_REST;
  const roll = turn * YOKE_ROLL;
  return (
    <div
      className={classes([
        'Dash__yokeBay',
        drag && 'Dash__yokeBay--held',
        flightLocked && 'Dash__yokeBay--locked',
      ])}
      title={`Тяните мышью: вбок — ${strafe ? 'сдвиг' : 'поворот'}, вверх и вниз — ход`}
      onMouseDown={begin}
    >
      <div className="Dash__plateTitle">ШТУРВАЛ</div>
      <svg className="Dash__yokeScale" viewBox="-100 -100 200 64">
        {YOKE_TICKS.map((angle) => (
          <line
            key={angle}
            className={angle ? 'Dash__yokeTick' : 'Dash__yokeTick--zero'}
            y1={-92}
            y2={angle ? -84 : -80}
            transform={`rotate(${angle})`}
          />
        ))}
        <path
          className="Dash__yokePointer"
          d="M0 -78l5 9h-10z"
          style={{ transform: `rotate(${roll}deg)` }}
        />
      </svg>
      <div className="Dash__yokePitch">
        <i style={{ top: `${50 - push * 50}%` }} />
      </div>
      <div className="Dash__yokeColumn" />
      <div
        className="Dash__yoke"
        style={{
          transform: `translate(-50%, ${-push * 9}px) scale(${1 - push * 0.07}) rotate(${roll}deg)`,
        }}
      />
      <button
        type="button"
        className="Dash__tuneKey"
        title="Где у корабля нос, куда поворачивать, чувствительность"
        onMouseDown={(event) => event.stopPropagation()}
        onClick={() => setTuning(true)}
      >
        <Icon name="sliders" /> КАЛИБРОВКА
      </button>
      <div className="Dash__yokeNote">
        {data.autopilot && data.autopilot_status
          ? data.autopilot_status
          : GEAR_NOTES[currentGear(data)]}
      </div>
    </div>
  );
};

// ——— Рычаг тяги: перетаскивание по пазу, фиксаторы, форсаж ———

export const ThrottleLever = () => {
  const { act, data, flightLocked } = useBridge();
  const maxCruise = data.max_cruise || 0;
  const locked = flightLocked || !maxCruise;
  const track = useRef<HTMLDivElement>(null);
  const [drag, setDrag] = useState<number | null>(null);
  const set = data.held_brake ? 0 : maxCruise ? (data.cruise || 0) / maxCruise : 0;
  const speed = maxCruise ? Math.min(1, (data.speed || 0) / maxCruise) : 0;
  const shown = drag ?? set;
  const fractionAt = (clientY: number) => {
    const box = track.current?.getBoundingClientRect();
    if (!box) {
      return 0;
    }
    return Math.max(0, Math.min(1, (box.bottom - clientY) / box.height));
  };
  const commit = (fraction: number) => {
    // Возле фиксатора рычаг защёлкивается на него.
    let snapped = fraction;
    for (const [, part] of THROTTLE_STEPS) {
      if (Math.abs(part - fraction) < 0.04) {
        snapped = part;
      }
    }
    if (snapped < 0.03) {
      act('full_stop');
    } else {
      act('set_cruise', { value: Math.max(1, Math.round(maxCruise * snapped)) });
    }
  };
  const begin = (event: React.MouseEvent) => {
    if (locked || event.button !== 0) {
      return;
    }
    const move = (moveEvent: MouseEvent) => setDrag(fractionAt(moveEvent.clientY));
    const up = (upEvent: MouseEvent) => {
      window.removeEventListener('mousemove', move);
      window.removeEventListener('mouseup', up);
      commit(fractionAt(upEvent.clientY));
      setDrag(null);
    };
    window.addEventListener('mousemove', move);
    window.addEventListener('mouseup', up);
    setDrag(fractionAt(event.clientY));
  };
  return (
    <div className={classes(['Dash__throttle', locked && 'Dash__throttle--locked'])}>
      <div className="Dash__plateTitle">ТЯГА</div>
      <div className="Dash__throttleBody">
        <div className="Dash__throttleScale">
          {[...THROTTLE_STEPS].reverse().map(([label, part]) => (
            <button
              key={label}
              type="button"
              disabled={locked}
              style={{ bottom: `${part * 100}%` }}
              className={classes([
                'Dash__detent',
                Math.abs(part - set) < 0.05 && 'Dash__detent--on',
              ])}
              onClick={() =>
                setThrottle(act, maxCruise, THROTTLE_STEPS.findIndex((step) => step[1] === part))
              }
            >
              {label}
            </button>
          ))}
        </div>
        <div className="Dash__throttleTrack" ref={track} onMouseDown={begin}>
          <div className="Dash__throttleSpeed" style={{ height: `${speed * 100}%` }} />
          <div
            className={classes(['Dash__throttleKnob', drag !== null && 'Dash__throttleKnob--drag'])}
            style={{ bottom: `${shown * 100}%` }}
          >
            <span>
              {shown >= 0.97 ? 'МАКС' : Math.round(shown * maxCruise)}
            </span>
          </div>
        </div>
      </div>
      <button
        type="button"
        disabled={locked}
        className={classes(['Dash__burner', data.overdrive && 'Dash__burner--on'])}
        title="Форсаж двигателей: тяга ×1,5, быстрый нагрев"
        onClick={() => act('toggle_overdrive')}
      >
        ФОРСАЖ
      </button>
      <div className="Bridge__keys">
        <Kbd>R</Kbd>
        <Kbd>F</Kbd> ход <Kbd>ПРОБЕЛ</Kbd> тормоз
      </div>
    </div>
  );
};

// ——— Список двигателей (по клику на лампу «ДВИГ») ———

export const EnginePanel = (props: { onClose: () => void }) => {
  const { act, data } = useBridge();
  return (
    <div className="Dash__popup">
      <div className="Dash__plateTitle">ДВИГАТЕЛИ</div>
      {data.engines.map((engine) => (
        <div key={engine.ref} className="Dash__engineRow">
          <span>
            {engine.name}
            <small>
              {engine.status} · тяга {engine.thrust}
              {engine.heat ? ` · ${engine.heat}°` : ''}
            </small>
          </span>
          <button
            type="button"
            className={classes(['Bridge__btn', engine.on && 'Bridge__btn--on'])}
            disabled={!!data.gunner}
            onClick={() => act('toggle_engine', { ref: engine.ref })}
          >
            {engine.on ? 'ВКЛ' : 'ВЫКЛ'}
          </button>
        </div>
      ))}
      {!data.engines.length && (
        <div className="Bridge__muted">Двигателей на борту нет.</div>
      )}
      <button type="button" className="Bridge__btn Bridge__btn--ghost" onClick={props.onClose}>
        ЗАКРЫТЬ
      </button>
    </div>
  );
};
