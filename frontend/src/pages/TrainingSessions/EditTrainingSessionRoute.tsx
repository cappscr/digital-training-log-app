import { useOutletContext } from 'react-router';
import { type TrainingSession } from '@/hooks/useTrainingSessions';
import { LogTrainingSessionForm } from '@/forms/log-training-session/LogTrainingSession';

export const EditTrainingSessionRoute = () => {
  const { trainingSessionToEdit } = useOutletContext<{
    trainingSessionToEdit: TrainingSession | null;
  }>();
  return (
    <LogTrainingSessionForm trainingSessionToEdit={trainingSessionToEdit} />
  );
};
