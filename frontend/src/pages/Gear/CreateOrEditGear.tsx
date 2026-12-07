import { Navigate, useParams } from 'react-router';
// import { Button } from '@/components/ui/button';
import { Loading } from '@/components/Loading';
import { useRunningShoe } from '@/hooks/useRunningShoes';
import { RunningShoeForm } from '@/forms/gear/RunningShoeForm';

export const CreateOrEditGearPage = () => {
  const { gearId } = useParams<{ gearId?: string }>();
  const isEditMode = !!gearId;
  const { runningShoe, isLoading, error } = useRunningShoe(gearId);

  if (isEditMode && !isLoading && runningShoe?.date_retired !== null) {
    return <Navigate to="/settings/gear" replace />;
  }

  if (error) return <div>Error: {error.message}</div>;

  return (
    <section className="mx-auto my-4 w-full max-w-md px-4">
      <h1 className="text-emphasis mb-8">
        {isEditMode ? 'Edit Running Shoe' : 'New Running Shoe'}
      </h1>
      {isLoading && <Loading />}
      {!isLoading && <RunningShoeForm runningShoeToEdit={runningShoe} />}
    </section>
  );
};
