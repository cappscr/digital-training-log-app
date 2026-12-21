import { LogTrainingSessionForm } from '@/forms/log-training-session/LogTrainingSession';

export const CreateTrainingSessionPage = () => {
  return (
    <section className="mx-auto my-4 w-full max-w-2xl px-4">
      <h1 className="text-emphasis mb-8">Log Training Session</h1>
      <LogTrainingSessionForm trainingSessionToEdit={null} />
    </section>
  );
};
