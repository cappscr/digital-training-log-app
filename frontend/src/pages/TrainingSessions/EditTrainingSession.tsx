import { Navigate, Outlet, useMatches, useParams } from 'react-router';
import { Loading } from '@/components/Loading';
import { useTrainingSession } from '@/hooks/useTrainingSessions';

export const EditTrainingSessionPage = () => {
  const { trainingSessionId } = useParams<{ trainingSessionId?: string }>();
  const { training_session, isLoading, error } =
    useTrainingSession(trainingSessionId);
  const routeHandle = useMatches().findLast(
    (match) =>
      typeof match.handle === 'object' &&
      match.handle !== null &&
      'title' in match.handle,
  )?.handle as { title: string } | undefined;

  if (error && error.status === 404) return <Navigate to="/not-found" />;

  if (error) return <div>Error: {error.message}</div>;

  return (
    <section className="mx-auto my-4 w-full max-w-2xl px-4">
      <h1 className="text-emphasis mb-8">
        {routeHandle?.title ?? 'Edit Training Session'}
      </h1>
      {isLoading && <Loading />}
      {!isLoading && (
        <Outlet context={{ trainingSessionToEdit: training_session }} />
      )}
    </section>
  );
};
