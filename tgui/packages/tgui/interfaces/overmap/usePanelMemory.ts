import { useEffect, useRef, useState } from 'react';

import { useBackend } from '../../backend';

type Remembering = { panel_memory?: Record<string, string> | null };

const SAVE_DELAY = 300;

const recall = <T>(saved: string | undefined, initial: T): T => {
  if (!saved) {
    return initial;
  }
  try {
    return JSON.parse(saved) as T;
  } catch {
    return initial;
  }
};

/** Состояние панели, которое пульт помнит и после закрытия окна. */
export const usePanelMemory = <T>(key: string, initial: T) => {
  const { act, data } = useBackend<Remembering>();
  const state = useState<T>(() => recall(data.panel_memory?.[key], initial));
  const text = JSON.stringify(state[0]);
  const stored = useRef(text);
  useEffect(() => {
    if (text === stored.current) {
      return;
    }
    const timer = setTimeout(() => {
      stored.current = text;
      act('panel_memory', { key, value: text });
    }, SAVE_DELAY);
    return () => clearTimeout(timer);
  }, [key, text]);
  return state;
};
