import type { LogTrainingSessionFormValues } from './logTrainingSessionSchemas';
import { toISODateString, parseDuration } from '@/lib/utils';

export const buildSubmitPayload = (
  values: LogTrainingSessionFormValues,
  id: string,
  sportDetailsId: string,
) => ({
  id,
  session_date: toISODateString(values.date),
  session_time: values.time ?? null,
  duration_seconds: parseDuration(values.duration),
  location_type: values.indoor_or_outdoor,
  notes: values.notes,
  sport_details: {
    id: sportDetailsId,
    kind: values.type,
  },
});
