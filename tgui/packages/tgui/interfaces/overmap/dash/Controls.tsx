import { useRef, useState } from 'react';
import { classes } from 'tgui-core/react';

import { THROTTLE_STEPS } from './bridgeMath';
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

// ——— Коробка режимов (H-образная кулиса) ———

type Gear = 'manual' | 'auto' | 'orbit' | 'brake' | 'hold' | 'follow';

/** Кулиса: верхний ряд и нижний ряд по три положения, нейтраль посередине. */
const GEARS: { id: Gear; label: string; column: number; top: boolean }[] = [
  { id: 'manual', label: 'РУЧН', column: 0, top: true },
  { id: 'auto', label: 'АВТО', column: 1, top: true },
  { id: 'orbit', label: 'ОРБИТА', column: 2, top: true },
  { id: 'brake', label: 'ТОРМ', column: 0, top: false },
  { id: 'hold', label: 'УДЕРЖ', column: 1, top: false },
  { id: 'follow', label: 'СОПР', column: 2, top: false },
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

const GATE_X = [22, 70, 118];
const GATE_TOP = 18;
const GATE_MID = 62;
const GATE_BOTTOM = 106;

export const Gearbox = () => {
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
        });
        return;
      case 'auto':
        if (resolved && !resolved.dockId) {
          runAction(act, 'course', resolved);
        } else if (!data.autopilot) {
          act('toggle_autopilot');
        }
    }
  };
  const knob = GEARS.find((entry) => entry.id === gear)!;
  return (
    <div className="Dash__gearbox">
      <div className="Dash__plateTitle">РЕЖИМ</div>
      <svg className="Dash__gate" viewBox="0 -8 140 142">
        <rect className="Dash__gatePlate" x={2} y={2} width={136} height={120} rx={8} />
        <path
          className="Dash__gateSlot"
          d={`M${GATE_X[0]} ${GATE_MID}H${GATE_X[2]}${GATE_X.map((x) => `M${x} ${GATE_TOP}V${GATE_BOTTOM}`).join('')}`}
        />
        {GEARS.map((entry) => {
          const x = GATE_X[entry.column];
          const y = entry.top ? GATE_TOP : GATE_BOTTOM;
          const blocked = why(entry.id);
          return (
            <g
              key={entry.id}
              className={classes([
                'Dash__gateStop',
                entry.id === gear && 'Dash__gateStop--on',
                blocked && 'Dash__gateStop--blocked',
              ])}
              onClick={() => shift(entry.id)}
            >
              <title>{blocked || entry.label}</title>
              <circle cx={x} cy={y} r={11} />
              <text x={x} y={entry.top ? y - 14 : y + 20}>
                {entry.label}
              </text>
            </g>
          );
        })}
        <g
          className="Dash__shifter"
          style={{
            transform: `translate(${GATE_X[knob.column]}px, ${knob.top ? GATE_TOP : GATE_BOTTOM}px)`,
          }}
        >
          <circle r={9} />
          <circle className="Dash__shifterShine" r={4} cx={-2} cy={-2} />
        </g>
      </svg>
      <div className="Dash__gearNote">
        {data.autopilot && data.autopilot_status
          ? data.autopilot_status
          : gear === 'manual'
            ? 'ручное управление'
            : gear === 'brake'
              ? 'полная остановка'
              : ''}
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
            <span>{Math.round(shown * maxCruise)}</span>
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
