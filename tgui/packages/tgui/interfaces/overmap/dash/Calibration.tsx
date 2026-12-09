import { classes } from 'tgui-core/react';

import { useBridge } from './parts';

/** Стороны корпуса на палубе: вверх экрана — север. */
const BOWS = [
  { angle: 0, id: 'up', title: 'Нос — вверх экрана' },
  { angle: 90, id: 'right', title: 'Нос — вправо' },
  { angle: 180, id: 'down', title: 'Нос — вниз' },
  { angle: 270, id: 'left', title: 'Нос — влево' },
];

const SCALE_MIN = 0.2;
const DEAD_ZONE_MAX = 0.5;

const Choice = (props: {
  label: string;
  options: [string, string];
  value: boolean;
  onPick: (value: number) => void;
}) => {
  const { label, options, value, onPick } = props;
  return (
    <div className="Dash__tuneRow">
      <span>{label}</span>
      <div className="Bridge__seg">
        {options.map((option, index) => (
          <button
            key={option}
            type="button"
            className={Number(value) === index ? 'Bridge__seg--on' : undefined}
            onClick={() => onPick(index)}
          >
            {option}
          </button>
        ))}
      </div>
    </div>
  );
};

const Stepper = (props: {
  label: string;
  value: number;
  step: number;
  min: number;
  max: number;
  onPick: (value: number) => void;
}) => {
  const { label, value, step, min, max, onPick } = props;
  const shift = (direction: number) =>
    onPick(
      Math.round(Math.max(min, Math.min(max, value + step * direction)) * 100) /
        100,
    );
  return (
    <div className="Dash__tuneRow">
      <span>{label}</span>
      <div className="Bridge__seg">
        <button type="button" onClick={() => shift(-1)}>
          −
        </button>
        <b>{Math.round(value * 100)} %</b>
        <button type="button" onClick={() => shift(1)}>
          +
        </button>
      </div>
    </div>
  );
};

/** Калибровка штурвала: где у корабля нос, куда и насколько резко он слушается руля. */
export const Calibration = (props: { onClose: () => void }) => {
  const { act, data } = useBridge();
  const tune = data.calibration;
  if (!tune) {
    return null;
  }
  const set = (option: string, value: number | null) =>
    act('calibrate', { option, value });
  const bow = tune.bow ?? null;
  const shown = bow ?? ((data.nose ?? data.facing) - data.facing + 360) % 360;
  return (
    <div className="Dash__tune">
      <div className="Dash__plateTitle">КАЛИБРОВКА</div>
      <button
        type="button"
        className="Dash__tuneClose"
        title="Вернуться к штурвалу"
        onClick={props.onClose}
      >
        ✕
      </button>
      <div className="Dash__tuneBow">
        {BOWS.map((side) => (
          <button
            key={side.id}
            type="button"
            title={side.title}
            className={classes([
              'Dash__tuneSide',
              `Dash__tuneSide--${side.id}`,
              bow === side.angle && 'Dash__tuneSide--on',
            ])}
            onClick={() => set('bow', side.angle)}
          >
            <i style={{ transform: `rotate(${side.angle}deg)` }} />
          </button>
        ))}
        <svg
          className="Dash__tuneShip"
          viewBox="-30 -34 60 68"
          style={{ transform: `rotate(${shown}deg)` }}
        >
          <path d="M0 -30 L12 -8 L26 14 L26 22 L9 18 L6 28 L-6 28 L-9 18 L-26 22 L-26 14 L-12 -8z" />
          <path className="Dash__tuneNose" d="M0 -30 L9 -13 L-9 -13z" />
        </svg>
      </div>
      <button
        type="button"
        className={classes([
          'Dash__tuneAuto',
          bow === null && 'Dash__tuneAuto--on',
        ])}
        title="Нос определяется по двигателям и метке корпуса"
        onClick={() => set('bow', null)}
      >
        НОС: {bow === null ? 'АВТО' : 'ВРУЧНУЮ'}
      </button>
      <Choice
        label="ПОВОРОТ"
        options={['ПРЯМО', 'ОБРАТНО']}
        value={!!tune.invert_turn}
        onPick={(value) => set('invert_turn', value)}
      />
      <Choice
        label="ХОД"
        options={['ПРЯМО', 'ОБРАТНО']}
        value={!!tune.invert_push}
        onPick={(value) => set('invert_push', value)}
      />
      <Choice
        label="ШТУРВАЛ"
        options={['ПОВОРОТ', 'СДВИГ']}
        value={!!tune.yoke_strafe}
        onPick={(value) => set('yoke_strafe', value)}
      />
      <Choice
        label="A и D"
        options={['СДВИГ', 'ПОВОРОТ']}
        value={!!tune.keys_swapped}
        onPick={(value) => set('keys_swapped', value)}
      />
      <Stepper
        label="СИЛА ПОВОРОТА"
        value={tune.turn_scale}
        step={0.1}
        min={SCALE_MIN}
        max={1}
        onPick={(value) => set('turn_scale', value)}
      />
      <Stepper
        label="СИЛА ХОДА"
        value={tune.push_scale}
        step={0.1}
        min={SCALE_MIN}
        max={1}
        onPick={(value) => set('push_scale', value)}
      />
      <Stepper
        label="СВОБОДНЫЙ ХОД"
        value={tune.dead_zone}
        step={0.05}
        min={0}
        max={DEAD_ZONE_MAX}
        onPick={(value) => set('dead_zone', value)}
      />
      <button
        type="button"
        className="Dash__tuneAuto"
        onClick={() => set('reset', null)}
      >
        СБРОСИТЬ
      </button>
    </div>
  );
};
