import { useParams } from 'react-router';
// import { Button } from '@/components/ui/button';
// import { Loading } from '@/components/Loading';
// import { useGear } from '@/hooks/useGear';
// import { LogTrainingSessionForm } from '@/forms/log-training-session/LogTrainingSession';

export const CreateOrEditGearPage = () => {
  const { gearId } = useParams<{ gearId?: string }>();
  const isEditMode = !!gearId;
  //const { training_session, isLoading, error } = useGear(gearId);

  // if (error) return <div>Error: {error.message}</div>;

  return (
    <section className="mx-auto my-4 w-full max-w-2xl px-4">
      <h1 className="text-emphasis mb-8">
        {isEditMode ? 'Edit Gear' : 'Add Gear'}
      </h1>
      {/* {isLoading && <Loading />} */}
      {/* !isLoading && (
        <LogTrainingSessionForm trainingSessionToEdit={training_session} />
      )} */}
    </section>
  );
};
