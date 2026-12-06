import type { RunningShoes } from '@/types/runningShoes';
import type { RunningShoeFormValues } from './runningShoeSchema';

export const defaultValuesFromRunningShoe = (
  runningShoe?: RunningShoes | null,
): RunningShoeFormValues => {
  return {
    brand: runningShoe?.brand ?? '',
    model: runningShoe?.model ?? '',
    nickname: runningShoe?.nickname ?? '',
    date_first_used: runningShoe?.date_first_used
      ? new Date(runningShoe.date_first_used)
      : null,
  };
};
