import { useState } from 'react';
import { type BooleanLike, classes } from 'tgui-core/react';

import { useBackend } from '../backend';
import { OvermapFrame } from './overmap/OvermapChrome';
import { GuardedButton, Lamp, Switch } from './overmap/dash/Instruments';
import type { CommsMessage } from './overmap/dash/types';
import { usePanelMemory } from './overmap/usePanelMemory';

type Cipher = { key: string; label: string; mask: string };

type Channel = {
  id: string;
  label: string;
  permanent: BooleanLike;
  receive: BooleanLike;
  transmit: BooleanLike;
};

type Transponder = {
  broadcast_name: string;
  broadcast_color: string;
  broadcasting: BooleanLike;
  distress: BooleanLike;
  identity_locked: BooleanLike;
  transmitting: BooleanLike;
  colors: { name: string; color: string }[];
  channels: Channel[];
};

type Signal = {
  ref: string;
  label: string;
  bearing: number;
  range: number;
  strength: number;
  transponder: BooleanLike;
  distress: BooleanLike;
  known: BooleanLike;
  capture: number | null;
};

type Buoy = {
  ref: string;
  label: string;
  bearing: number;
  range: number;
  hacking: number | null;
  ours: BooleanLike;
  mode: string | null;
  minutes: number;
};

type DbEntry = {
  ref: string;
  name: string;
  kind: string;
  source: string;
  by?: string | null;
  age: number;
  identified: BooleanLike;
};

type CommsData = {
  linked: BooleanLike;
  vessel_name?: string;
  sector_name?: string;
  can_send: BooleanLike;
  cooldown: number;
  jammed: BooleanLike;
  max_body: number;
  send_key: string;
  messages: CommsMessage[];
  ciphers: Cipher[];
  transponder: Transponder | null;
  has_transponder: BooleanLike;
  contact_db: DbEntry[];
  iff_masked: BooleanLike;
  intercept: {
    online: BooleanLike;
    signals: Signal[];
    cracking: Record<string, number>;
    buoys: Buoy[];
  } | null;
};

const SOURCE_LABELS: Record<string, string> = {
  scan: 'скан',
  dump: 'дамп',
  manual: 'вручную',
  comms: 'перехват',
  admin: 'служебно',
};

const pad3 = (value: number) => String(Math.round(value)).padStart(3, '0');

const Air = () => {
  const { act, data } = useBackend<CommsData>();
  const [text, setText] = usePanelMemory('draft', '');
  const [key, setKey] = usePanelMemory('draft_key', data.send_key || '');
  const [decryptKey, setDecryptKey] = usePanelMemory('draft_decrypt', '');
  const cracking = data.intercept?.cracking || {};
  const send = () => {
    if (!text.trim() || !data.can_send) {
      return;
    }
    act('send', { text, key });
    setText('');
  };
  return (
    <div className="Dash__screen Comms__air">
      <div className="Dash__commsLog">
        {data.messages.map((message) => {
          const locked = !!message.encrypted && !message.unlocked;
          const progress = cracking[message.id];
          return (
            <div
              key={message.id}
              className={classes([
                'Dash__commsLine',
                locked && 'Dash__commsLine--locked',
              ])}
            >
              <b>{message.sender}</b>
              <small>
                {message.channel} · {message.time} назад
              </small>
              <span>{message.text}</span>
              {locked && (
                <span className="Comms__lockRow">
                  <button
                    type="button"
                    className="Bridge__btn"
                    disabled={!decryptKey}
                    onClick={() =>
                      act('decrypt', { id: message.id, key: decryptKey })
                    }
                  >
                    КЛЮЧОМ
                  </button>
                  <button
                    type="button"
                    className="Bridge__btn"
                    disabled={!data.intercept?.online || progress !== undefined}
                    onClick={() => act('int_crack', { id: message.id })}
                  >
                    {progress !== undefined
                      ? `ВСКРЫТИЕ ${Math.round(progress * 100)} %`
                      : 'ВСКРЫТЬ ПЕРЕХВАТОМ'}
                  </button>
                </span>
              )}
            </div>
          );
        })}
        {!data.messages.length && (
          <div className="Bridge__muted">Эфир молчит.</div>
        )}
      </div>
      <div className="Comms__keys">
        <select
          className="Dash__commsInput"
          value={key}
          onChange={(event) => setKey(event.target.value)}
        >
          <option value="">Открытый эфир</option>
          {data.ciphers.map((cipher) => (
            <option key={cipher.key} value={cipher.key}>
              {cipher.label} ({cipher.mask})
            </option>
          ))}
        </select>
        <input
          className="Dash__commsInput"
          value={decryptKey}
          placeholder="Ключ для расшифровки"
          onChange={(event) => setDecryptKey(event.target.value)}
        />
      </div>
      <div className="Dash__commsSend">
        <input
          className="Dash__commsInput"
          value={text}
          maxLength={data.max_body}
          placeholder={
            data.jammed
              ? 'Помехи гипертранслятора'
              : data.can_send
                ? 'Сообщение'
                : `Передатчик остывает: ${data.cooldown} с`
          }
          onChange={(event) => setText(event.target.value)}
          onKeyDown={(event) => {
            if (event.key === 'Enter') {
              send();
            }
          }}
        />
        <button
          type="button"
          className="Bridge__btn Bridge__btn--on"
          disabled={!data.can_send || !text.trim()}
          onClick={send}
        >
          ПЕРЕДАТЬ
        </button>
      </div>
    </div>
  );
};

const TransponderPlate = () => {
  const { act, data } = useBackend<CommsData>();
  const beacon = data.transponder;
  const [name, setName] = useState(beacon?.broadcast_name || '');
  if (!beacon) {
    return (
      <div className="Comms__plate">
        <div className="Dash__plateTitle">ТРАНСПОНДЕР</div>
        <div className="Bridge__muted">
          {data.has_transponder
            ? 'Транспондер не отвечает: нет питания или он сломан.'
            : 'Транспондера на борту нет.'}
        </div>
      </div>
    );
  }
  return (
    <div className="Comms__plate">
      <div className="Dash__plateTitle">ТРАНСПОНДЕР</div>
      <div className="Comms__row">
        <input
          className="Dash__commsInput"
          value={name}
          disabled={!!beacon.identity_locked}
          onChange={(event) => setName(event.target.value)}
          onBlur={() =>
            name !== beacon.broadcast_name && act('tx_set_name', { name })
          }
        />
        <div className="Comms__colors">
          {beacon.colors.map((color) => (
            <button
              key={color.name}
              type="button"
              title={color.name}
              className={classes([
                'Comms__color',
                color.color === beacon.broadcast_color && 'Comms__color--on',
              ])}
              style={{ background: color.color }}
              onClick={() => act('tx_set_color', { name: color.name })}
            />
          ))}
        </div>
      </div>
      <div className="Comms__row">
        <Switch
          label="ЭФИР"
          on={beacon.broadcasting}
          onClick={() => act('tx_toggle_broadcast')}
        />
        <div className="Comms__channels">
          {beacon.channels.map((channel) => (
            <div key={channel.id} className="Comms__channel">
              <span>{channel.label}</span>
              <button
                type="button"
                className={classes([
                  'Bridge__btn',
                  channel.receive && 'Bridge__btn--on',
                ])}
                onClick={() =>
                  act('tx_toggle_channel', { id: channel.id, side: 'receive' })
                }
              >
                ПРИЁМ
              </button>
              <button
                type="button"
                className={classes([
                  'Bridge__btn',
                  channel.transmit && 'Bridge__btn--on',
                ])}
                onClick={() =>
                  act('tx_toggle_channel', {
                    id: channel.id,
                    side: 'transmit',
                  })
                }
              >
                ПЕРЕДАЧА
              </button>
            </div>
          ))}
        </div>
        <GuardedButton
          label={beacon.distress ? 'СНЯТЬ SOS' : 'SOS'}
          armed={beacon.distress}
          title="Откиньте крышку и удерживайте, чтобы подать или снять сигнал бедствия"
          onHold={() => act('tx_toggle_distress')}
        />
      </div>
    </div>
  );
};

const BUOY_MODES: { mode: string; label: string; title: string }[] = [
  { mode: 'normal', label: 'ПРАВДА', title: 'Буй работает как обычно' },
  {
    mode: 'silent',
    label: 'ТИШИНА',
    title: 'Буй пропадает с карт всех остальных кораблей',
  },
  {
    mode: 'shifted',
    label: 'СДВИГ',
    title: 'Остальные корабли видят буй в другом, ложном месте',
  },
  {
    mode: 'distress',
    label: 'SOS',
    title: 'Буй подаёт ложный сигнал бедствия',
  },
];

const BuoyRow = (props: { buoy: Buoy }) => {
  const { act } = useBackend<CommsData>();
  const { buoy } = props;
  return (
    <div className="Comms__buoy">
      <div className="Comms__signal">
        <b>{buoy.label}</b>
        <small>
          {pad3(buoy.bearing)}° · {buoy.range.toFixed(1)} кл
          {buoy.ours ? ` · взломан, ещё ${buoy.minutes} мин` : ''}
        </small>
        {!buoy.ours && (
          <button
            type="button"
            className="Bridge__btn"
            disabled={buoy.hacking !== null}
            onClick={() => act('int_buoy_hack', { ref: buoy.ref })}
          >
            {buoy.hacking !== null
              ? `${Math.round(buoy.hacking * 100)} %`
              : 'ВЗЛОМАТЬ'}
          </button>
        )}
      </div>
      {!!buoy.ours && (
        <div className="Comms__buoyModes">
          {BUOY_MODES.map((entry) => (
            <button
              key={entry.mode}
              type="button"
              title={entry.title}
              className={classes([
                'Bridge__btn',
                buoy.mode === entry.mode && 'Bridge__btn--on',
              ])}
              onClick={() =>
                act('int_buoy_mode', { ref: buoy.ref, mode: entry.mode })
              }
            >
              {entry.label}
            </button>
          ))}
        </div>
      )}
    </div>
  );
};

const Intercept = () => {
  const { act, data } = useBackend<CommsData>();
  const intercept = data.intercept;
  return (
    <div className="Dash__screen Comms__list">
      <div className="Comms__head">ПЕРЕХВАТ СИГНАЛОВ</div>
      {!intercept ? (
        <div className="Bridge__muted">
          Система перехвата не установлена или выключена.
        </div>
      ) : (
        <>
          {intercept.signals.map((signal) => (
            <div key={signal.ref} className="Comms__signal">
              <span className="Comms__bar">
                <i style={{ width: `${signal.strength * 100}%` }} />
              </span>
              <b>{signal.label}</b>
              <small>
                {pad3(signal.bearing)}° · {signal.range.toFixed(1)} кл
                {signal.transponder ? ' · транспондер' : ' · излучение'}
                {signal.distress ? ' · SOS' : ''}
              </small>
              <button
                type="button"
                className="Bridge__btn"
                disabled={!!signal.known || signal.capture !== null}
                onClick={() => act('int_capture', { ref: signal.ref })}
              >
                {signal.known
                  ? 'В БАЗЕ'
                  : signal.capture !== null
                    ? `${Math.round(signal.capture * 100)} %`
                    : 'ОПОЗНАТЬ'}
              </button>
            </div>
          ))}
          {!intercept.signals.length && (
            <div className="Bridge__muted">Эфир чист.</div>
          )}
          {!!intercept.buoys?.length && (
            <div className="Comms__head">БУИ РЯДОМ</div>
          )}
          {intercept.buoys?.map((buoy) => (
            <BuoyRow key={buoy.ref} buoy={buoy} />
          ))}
        </>
      )}
    </div>
  );
};

const ContactBase = () => {
  const { act, data } = useBackend<CommsData>();
  return (
    <div className="Dash__screen Comms__list">
      <div className="Comms__head">БАЗА КОНТАКТОВ · {data.contact_db.length}</div>
      {data.contact_db.map((entry) => (
        <div key={entry.ref} className="Comms__signal">
          <b>{entry.name}</b>
          <small>
            {SOURCE_LABELS[entry.source] || entry.source}
            {entry.by ? ` · ${entry.by}` : ''} · {entry.age} мин
            {entry.identified ? '' : ' · не опознан'}
          </small>
          <button
            type="button"
            className="Bridge__btn"
            onClick={() => act('db_forget', { ref: entry.ref })}
          >
            УДАЛИТЬ
          </button>
        </div>
      ))}
      {!data.contact_db.length && (
        <div className="Bridge__muted">База пуста.</div>
      )}
    </div>
  );
};

export const OvermapComms = () => {
  const { act, data } = useBackend<CommsData>();
  return (
    <OvermapFrame
      title={`Пульт связиста${data.vessel_name ? ` — ${data.vessel_name}` : ''}`}
      width={1060}
      height={720}
      linked={data.linked}
      onRelink={() => act('relink')}
    >
      <div className="Bridge Dash Comms">
        <div className="Dash__header">
          <div className="Dash__nameplate">
            <b>СВЯЗЬ</b>
            <small>{data.sector_name || '—'}</small>
          </div>
          <div
            className={classes([
              'Dash__lcd',
              data.jammed || data.iff_masked ? 'Dash__lcd--warn' : null,
            ])}
          >
            <span className="Dash__lcdText">
              {data.jammed
                ? 'Помехи гипертранслятора: связь недоступна'
                : data.iff_masked
                  ? 'Ионный газ: IFF не читается, эфир с помехами'
                  : data.transponder?.broadcasting
                    ? `В эфире как «${data.transponder.broadcast_name}»`
                    : 'Транспондер молчит'}
            </span>
          </div>
          <div className="Dash__lamps Comms__lamps">
            <Lamp label="ЭФИР" tone="green" on={data.transponder?.broadcasting} />
            <Lamp
              label="SOS"
              tone="red"
              on={data.transponder?.distress}
              blink={data.transponder?.distress}
            />
            <Lamp label="ИОНЫ" tone="amber" on={data.iff_masked} />
            <Lamp label="ПЕРЕХВАТ" tone="blue" on={data.intercept?.online} />
          </div>
        </div>
        <div className="Comms__body">
          <Air />
          <div className="Comms__side">
            <TransponderPlate />
            <Intercept />
            <ContactBase />
          </div>
        </div>
      </div>
    </OvermapFrame>
  );
};
