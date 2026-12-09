import { type ReactNode, useEffect, useRef, useState } from 'react';
import { type BooleanLike, classes } from 'tgui-core/react';

import { HOLD_TIME } from './parts';

// Приборы панели пилота: сегментные шкалы, индикаторы, цифровые счётчики, переключатели.

const toRad = (degrees: number) => (degrees * Math.PI) / 180;
const polar = (radius: number, degrees: number) => [
  Math.sin(toRad(degrees)) * radius,
  -Math.cos(toRad(degrees)) * radius,
];

const arcPath = (radius: number, from: number, to: number) => {
  const [x1, y1] = polar(radius, from);
  const [x2, y2] = polar(radius, to);
  return `M${x1} ${y1}A${radius} ${radius} 0 ${to - from > 180 ? 1 : 0} 1 ${x2} ${y2}`;
};

type GaugeProps = {
  value: number;
  min?: number;
  max: number;
  label: string;
  unit?: string;
  /** Подписанных делений (включая крайние). */
  marks?: number;
  /** С какого значения начинается красная зона. */
  red?: number;
  /** Метка заданного значения (например, крейсерской). */
  bug?: number | null;
  /** Размах дуги, градусы. */
  sweep?: number;
  size: number;
  digits?: number;
  readout?: string;
  className?: string;
};

const GAUGE_SEGMENTS = 44;

/** Сегментный прибор: дуга набирается светящимися делениями, значение — в центре. */
export const Gauge = (props: GaugeProps) => {
  const {
    value,
    min = 0,
    max,
    label,
    unit,
    marks = 6,
    red,
    bug,
    sweep = 250,
    size,
    digits = 0,
    readout,
  } = props;
  const start = -sweep / 2;
  const small = size < 110;
  const count = small ? GAUGE_SEGMENTS / 2 : GAUGE_SEGMENTS;
  const clamped = (at: number) => Math.max(min, Math.min(max, at));
  const angleOf = (at: number) =>
    start + ((clamped(at) - min) / (max - min || 1)) * sweep;
  const zero = clamped(0);
  const step = (max - min) / count;
  const segments: ReactNode[] = [];
  for (let index = 0; index < count; index++) {
    const middle = min + step * (index + 0.5);
    const lit =
      value >= zero
        ? middle >= zero && middle <= value
        : middle <= zero && middle >= value;
    const from = start + (index / count) * sweep + 0.7;
    const to = start + ((index + 1) / count) * sweep - 0.7;
    segments.push(
      <path
        key={index}
        className={classes([
          'Dash__segment',
          lit && 'Dash__segment--lit',
          red !== undefined && middle >= red && 'Dash__segment--red',
        ])}
        d={arcPath(45, from, to)}
      />,
    );
  }
  const labels: ReactNode[] = [];
  if (!small) {
    for (let index = 0; index < marks; index++) {
      const at = min + (index / (marks - 1)) * (max - min);
      const [x, y] = polar(33, angleOf(at));
      labels.push(
        <text key={index} className="Dash__tickLabel" x={x} y={y + 2.5}>
          {Number(at.toFixed(digits))}
        </text>,
      );
    }
  }
  return (
    <svg
      className={classes([
        'Dash__gauge',
        small && 'Dash__gauge--small',
        props.className,
      ])}
      width={size}
      height={size}
      viewBox="-54 -54 108 108"
    >
      <path
        className="Dash__gaugeRail"
        d={arcPath(51, start, start + sweep)}
      />
      {segments}
      {labels}
      <text className="Dash__gaugeReadout" y={small ? 9 : 8}>
        {readout ?? Number(value.toFixed(digits))}
      </text>
      {unit && (
        <text className="Dash__gaugeUnit" y={small ? 18 : 19}>
          {unit}
        </text>
      )}
      <text className="Dash__gaugeLabel" y={small ? 47 : 44}>
        {label}
      </text>
      {bug !== null && bug !== undefined && (
        <g
          className="Dash__bugTurn"
          style={{ transform: `rotate(${angleOf(bug)}deg)` }}
        >
          <path className="Dash__bug" d="M-4 -54h8l-4 8z" />
        </g>
      )}
    </svg>
  );
};

/** Курсоуказатель: нос корабля, вектор скорости, удерживаемый курс. */
export const Compass = (props: {
  nose: number;
  vector?: number | null;
  hold?: number | null;
  size: number;
}) => {
  const ticks: ReactNode[] = [];
  for (let angle = 0; angle < 360; angle += 10) {
    const major = angle % 30 === 0;
    const [x1, y1] = polar(50, angle);
    const [x2, y2] = polar(major ? 43 : 47, angle);
    ticks.push(
      <line
        key={angle}
        className={major ? 'Dash__tickMajor' : 'Dash__tick'}
        x1={x1}
        y1={y1}
        x2={x2}
        y2={y2}
      />,
    );
  }
  const letters: [string, number][] = [
    ['С', 0],
    ['В', 90],
    ['Ю', 180],
    ['З', 270],
  ];
  return (
    <svg
      className="Dash__gauge Dash__compass"
      width={props.size}
      height={props.size}
      viewBox="-54 -54 108 108"
    >
      {ticks}
      {letters.map(([letter, angle]) => {
        const [x, y] = polar(35, angle);
        return (
          <text key={letter} className="Dash__compassLetter" x={x} y={y + 3}>
            {letter}
          </text>
        );
      })}
      {props.hold !== null && props.hold !== undefined && (
        <g transform={`rotate(${props.hold})`}>
          <path className="Dash__bug" d="M-4 -54h8l-4 8z" />
        </g>
      )}
      {props.vector !== null && props.vector !== undefined && (
        <g transform={`rotate(${props.vector})`}>
          <path className="Dash__vector" d="M0 -46l4 5l-4 5l-4 -5z" />
        </g>
      )}
      <g
        className="Dash__needle"
        style={{ transform: `rotate(${props.nose}deg)` }}
      >
        <path d="M0 -24L11 15L0 8L-11 15Z" />
      </g>
    </svg>
  );
};

export type LampTone = 'green' | 'amber' | 'red' | 'blue';

/** Индикатор с подписью; blink — мигание при тревоге. */
export const Lamp = (props: {
  label: string;
  tone: LampTone;
  on?: BooleanLike;
  blink?: BooleanLike;
  title?: string;
  onClick?: () => void;
}) => (
  <div
    className={classes([
      'Dash__lamp',
      `Dash__lamp--${props.tone}`,
      props.on && 'Dash__lamp--on',
      props.on && props.blink && 'Dash__lamp--blink',
      props.onClick && 'Dash__lamp--button',
    ])}
    title={props.title}
    onClick={props.onClick}
  >
    <i />
    <span>{props.label}</span>
  </div>
);

/** Цифровой счётчик с ведущими нулями. */
export const Digits = (props: {
  value: number;
  whole: number;
  decimals?: number;
  label: string;
}) => {
  const decimals = props.decimals || 0;
  const [whole, fraction] = Math.max(0, props.value)
    .toFixed(decimals)
    .split('.');
  return (
    <div className="Dash__digits">
      <small>{props.label}</small>
      <b>
        <span>{'0'.repeat(Math.max(0, props.whole - whole.length))}</span>
        {whole}
        {!!fraction && <em>,{fraction}</em>}
      </b>
    </div>
  );
};

/** Сенсорный переключатель с индикатором. */
export const Switch = (props: {
  label: string;
  on?: BooleanLike;
  disabled?: BooleanLike;
  title?: string;
  onClick: () => void;
}) => (
  <button
    type="button"
    title={props.title}
    disabled={!!props.disabled}
    className={classes(['Dash__switch', props.on && 'Dash__switch--on'])}
    onClick={props.onClick}
  >
    <i />
    <span>{props.label}</span>
    <em>{props.on ? 'ВКЛ' : 'ВЫКЛ'}</em>
  </button>
);

/** Кнопка под откидной крышкой: удерживать, пока не заполнится. */
export const GuardedButton = (props: {
  label: string;
  armed?: BooleanLike;
  disabled?: BooleanLike;
  title?: string;
  onHold: () => void;
}) => {
  const [open, setOpen] = useState(false);
  const [holding, setHolding] = useState(false);
  const timer = useRef<ReturnType<typeof setTimeout> | undefined>(undefined);
  const stop = () => {
    clearTimeout(timer.current);
    setHolding(false);
  };
  useEffect(() => () => clearTimeout(timer.current), []);
  return (
    <div
      className={classes([
        'Dash__guard',
        open && 'Dash__guard--open',
        props.armed && 'Dash__guard--armed',
      ])}
      title={props.title}
    >
      <button
        type="button"
        disabled={!!props.disabled || !open}
        className={classes(['Dash__guardKey', holding && 'Dash__guardKey--hold'])}
        onMouseDown={(event) => {
          if (event.button !== 0 || props.disabled) {
            return;
          }
          setHolding(true);
          timer.current = setTimeout(() => {
            setHolding(false);
            setOpen(false);
            props.onHold();
          }, HOLD_TIME);
        }}
        onMouseUp={stop}
        onMouseLeave={stop}
      >
        {props.label}
      </button>
      <button
        type="button"
        disabled={!!props.disabled}
        className="Dash__guardCover"
        onClick={() => setOpen(!open)}
      >
        {open ? '' : props.label}
      </button>
    </div>
  );
};
