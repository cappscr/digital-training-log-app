import { useOutletContext } from 'react-router';
import { LogTrainingSessionForm } from '@/forms/log-training-session/LogTrainingSession';
import { type TrainingSession } from '@/hooks/useTrainingSessions';

export const EditTrainingSessionRoute = () => {
  const { trainingSessionToEdit } = useOutletContext<{
    trainingSessionToEdit: TrainingSession | null;
  }>();

  return (
    <LogTrainingSessionForm trainingSessionToEdit={trainingSessionToEdit} />
  );
};
