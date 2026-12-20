import { type TrainingSession } from '@/hooks/useTrainingSessions';
import type { LogTrainingSessionFormValues } from './logTrainingSessionSchemas';
import {
  SPORT_DETAIL_TYPES,
  type SportDetailType,
} from '@/constants/sportDetails';

export const defaultValuesFromSession = (
  session?: TrainingSession | null,
): LogTrainingSessionFormValues => {
  if (!session)
    return {
      date: new Date(),
      time: '',
      indoor_or_outdoor: 'outdoor',
      duration: '',
      notes: '',
      type: 'running',
    };

  return {
    date: new Date(session.session_date + 'T00:00:00'),
    time: session.session_time ?? '',
    indoor_or_outdoor: session.location_type,
    duration: session.duration ?? '',
    notes: session.notes ?? '',
    type: SPORT_DETAIL_TYPES[session.sport_details_type] as SportDetailType,
  };
};
