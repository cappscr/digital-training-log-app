import type { RunningShoes } from '@/types/runningShoes';
import type { RunningShoeFormValues } from './runningShoeSchema';
import { parseISODate } from '@/lib/utils';

export const defaultValuesFromRunningShoe = (
  runningShoe?: RunningShoes | null,
): RunningShoeFormValues => {
  return {
    brand: runningShoe?.brand ?? '',
    model: runningShoe?.model ?? '',
    nickname: runningShoe?.nickname ?? '',
    date_first_used: runningShoe?.date_first_used
      ? (parseISODate(runningShoe.date_first_used) ?? null)
      : null,
  };
};
