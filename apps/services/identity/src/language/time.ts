import type { Language } from './language';

/** Times in words, by the rules of a language: "24 hours", "24 часа", "через 2 минуты" */
export function timeIn(language: Language) {
  const length = (unit: 'hour' | 'minute') =>
    new Intl.NumberFormat(language, {
      style: 'unit',
      unit,
      unitDisplay: 'long',
    });
  const [hour, minute] = [length('hour'), length('minute')];
  const fromNow = new Intl.RelativeTimeFormat(language);
  return {
    hours: (count: number) => hour.format(count),
    minutes: (count: number) => minute.format(count),
    inMinutes: (count: number) => fromNow.format(count, 'minute'),
  };
}
