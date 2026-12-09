import { classes } from 'tgui-core/react';

import { usePanelMemory } from '../usePanelMemory';
import { Btn, useBridge } from './parts';

/** Секция связи на панели пилота: последние сообщения сектора и короткая передача. */
export const CommsDeck = () => {
  const { act, data } = useBridge();
  const [text, setText] = usePanelMemory('draft', '');
  const comms = data.comms;
  if (!comms) {
    return (
      <div className="Bridge__muted">
        На борту нет исправной панели секторной связи.
      </div>
    );
  }
  const send = () => {
    if (!text.trim() || !comms.can_send) {
      return;
    }
    act('comms_send', { text, key: comms.send_key });
    setText('');
  };
  return (
    <div className="Dash__comms">
      <div className="Dash__commsLog">
        {comms.messages.map((message) => (
          <div
            key={message.id}
            className={classes([
              'Dash__commsLine',
              message.encrypted && !message.unlocked && 'Dash__commsLine--locked',
            ])}
          >
            <b>{message.sender}</b>
            <small>
              {message.channel} · {message.time} назад
            </small>
            <span>{message.text}</span>
          </div>
        ))}
        {!comms.messages.length && <div className="Bridge__muted">Эфир молчит.</div>}
      </div>
      <div className="Dash__commsSend">
        <input
          className="Dash__commsInput"
          value={text}
          maxLength={300}
          placeholder={
            comms.can_send
              ? comms.send_key
                ? 'Сообщение (шифр панели связи)'
                : 'Сообщение в открытый эфир'
              : `Передатчик остывает: ${comms.cooldown} с`
          }
          onChange={(event) => setText(event.target.value)}
          onKeyDown={(event) => {
            if (event.key === 'Enter') {
              send();
            }
          }}
        />
        <Btn on disabled={!comms.can_send || !text.trim()} onClick={send}>
          ПЕРЕДАТЬ
        </Btn>
      </div>
    </div>
  );
};
