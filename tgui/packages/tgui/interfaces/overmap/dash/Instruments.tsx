import { type ReactNode, useEffect, useRef, useState } from 'react';
import { type BooleanLike, classes } from 'tgui-core/react';

import { HOLD_TIME } from './parts';

// Приборы панели пилота: стрелочные циферблаты, лампы, барабанный счётчик, тумблеры.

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
  /** Мелких делений между подписанными. */
  minor?: number;
  /** С какого значения начинается красная зона. */
  red?: number;
  /** Риска заданного значения (например, крейсерской). */
  bug?: number | null;
  /** Полный ход стрелки, градусы. */
  sweep?: number;
  size: number;
  digits?: number;
  readout?: string;
  className?: string;
};

/** Стрелочный прибор. Стрелка ходит плавно (CSS), шкала и красная зона — SVG. */
export const Gauge = (props: GaugeProps) => {
  const {
    value,
    min = 0,
    max,
    label,
    unit,
    marks = 6,
    minor = 4,
    red,
    bug,
    sweep = 240,
    size,
    digits = 0,
    readout,
  } = props;
  const start = -sweep / 2;
  const angleOf = (at: number) =>
    start + (Math.max(min, Math.min(max, at)) - min) / (max - min || 1) * sweep;
  const ticks: ReactNode[] = [];
  const steps = (marks - 1) * (minor + 1);
  for (let index = 0; index <= steps; index++) {
    const angle = start + (index / steps) * sweep;
    const major = index % (minor + 1) === 0;
    const [x1, y1] = polar(44, angle);
    const [x2, y2] = polar(major ? 36 : 40, angle);
    ticks.push(
      <line
        key={index}
        className={major ? 'Dash__tickMajor' : 'Dash__tick'}
        x1={x1}
        y1={y1}
        x2={x2}
        y2={y2}
      />,
    );
    if (major) {
      const at = min + (index / steps) * (max - min);
      const [tx, ty] = polar(28, angle);
      ticks.push(
        <text key={`t${index}`} className="Dash__tickLabel" x={tx} y={ty + 3}>
          {Number(at.toFixed(digits))}
        </text>,
      );
    }
  }
  return (
    <svg
      className={classes(['Dash__gauge', props.className])}
      width={size}
      height={size}
      viewBox="-54 -54 108 108"
    >
      <circle className="Dash__bezel" r={53} />
      <circle className="Dash__face" r={48} />
      {red !== undefined && red < max && (
        <path className="Dash__redline" d={arcPath(42, angleOf(red), start + sweep)} />
      )}
      {ticks}
      <text className="Dash__gaugeLabel" y={27}>
        {label}
      </text>
      {unit && (
        <text className="Dash__gaugeUnit" y={-14}>
          {unit}
        </text>
      )}
      {readout !== undefined && (
        <text className="Dash__gaugeReadout" y={41}>
          {readout}
        </text>
      )}
      {bug !== null && bug !== undefined && (
        <g transform={`rotate(${angleOf(bug)})`}>
          <path className="Dash__bug" d="M-3 -47h6l-3 6z" />
        </g>
      )}
      <g className="Dash__needle" style={{ transform: `rotate(${angleOf(value)}deg)` }}>
        <path d="M-2.2 6L0 -42L2.2 6Z" />
      </g>
      <circle className="Dash__hub" r={5} />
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
    const [x1, y1] = polar(46, angle);
    const [x2, y2] = polar(major ? 39 : 43, angle);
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
      <circle className="Dash__bezel" r={53} />
      <circle className="Dash__face" r={48} />
      {ticks}
      {letters.map(([letter, angle]) => {
        const [x, y] = polar(31, angle);
        return (
          <text key={letter} className="Dash__tickLabel" x={x} y={y + 3}>
            {letter}
          </text>
        );
      })}
      {props.hold !== null && props.hold !== undefined && (
        <g transform={`rotate(${props.hold})`}>
          <path className="Dash__bug" d="M-3.5 -48h7l-3.5 7z" />
        </g>
      )}
      {props.vector !== null && props.vector !== undefined && (
        <g transform={`rotate(${props.vector})`}>
          <circle className="Dash__vector" cy={-40} r={3} />
        </g>
      )}
      <g className="Dash__needle" style={{ transform: `rotate(${props.nose}deg)` }}>
        <path d="M0 -36L6 -12L0 -17L-6 -12Z" />
        <path className="Dash__needleTail" d="M-1.6 -14L0 24L1.6 -14Z" />
      </g>
      <circle className="Dash__hub" r={4} />
    </svg>
  );
};

export type LampTone = 'green' | 'amber' | 'red' | 'blue';

/** Сигнальная лампа с подписью; blink — мигание при тревоге. */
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

const DRUM_DIGITS = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9];

/** Механический барабанный счётчик: каждая цифра — прокручивающийся барабан. */
export const Drums = (props: {
  value: number;
  whole: number;
  decimals?: number;
  label: string;
}) => {
  const decimals = props.decimals || 0;
  const scaled = Math.max(0, Math.floor(props.value * 10 ** decimals));
  const width = props.whole + decimals;
  const text = String(scaled % 10 ** width).padStart(width, '0');
  return (
    <div className="Dash__odo">
      <span className="Dash__odoLabel">{props.label}</span>
      <span className="Dash__drums">
        {text.split('').map((digit, index) => (
          <span
            key={index}
            className={classes([
              'Dash__drum',
              index >= props.whole && 'Dash__drum--fraction',
            ])}
          >
            <span
              className="Dash__drumStrip"
              style={{ transform: `translateY(${-Number(digit) * 1.2}em)` }}
            >
              {DRUM_DIGITS.map((face) => (
                <i key={face}>{face}</i>
              ))}
            </span>
          </span>
        ))}
      </span>
    </div>
  );
};

/** Тумблер с откидным рычажком: вверх — включено. */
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
    <span className="Dash__switchState">{props.on ? 'ВКЛ' : 'ВЫКЛ'}</span>
    <span className="Dash__switchBase">
      <i />
    </span>
    <span className="Dash__switchLabel">{props.label}</span>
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
