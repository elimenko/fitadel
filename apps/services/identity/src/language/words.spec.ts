import { timeIn } from './time';
import { WORDS } from './words';

describe('numbers and their words', () => {
  it.each([
    { minutes: 1, en: 'in 1 minute', ru: 'через 1 минуту' },
    { minutes: 2, en: 'in 2 minutes', ru: 'через 2 минуты' },
    { minutes: 5, en: 'in 5 minutes', ru: 'через 5 минут' },
    { minutes: 21, en: 'in 21 minutes', ru: 'через 21 минуту' },
  ])('fit together when $minutes min are left', ({ minutes, en, ru }) => {
    expect(WORDS.en.tooManyAttempts(minutes)).toBe(
      `Too many attempts. Try again ${en}.`,
    );
    expect(WORDS.ru.tooManyAttempts(minutes)).toBe(
      `Слишком много попыток. Попробуйте ещё раз ${ru}.`,
    );
  });

  it('fit together for the time a link works', () => {
    expect([timeIn('en').hours(24), timeIn('en').minutes(30)]).toEqual([
      '24 hours',
      '30 minutes',
    ]);
    expect([timeIn('ru').hours(24), timeIn('ru').minutes(30)]).toEqual([
      '24 часа',
      '30 минут',
    ]);
  });
});
