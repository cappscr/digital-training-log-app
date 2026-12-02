import { Loading } from '@/components/Loading';
import { EmptyGear } from '@/components/gear/EmptyGear';
import { useRunningShoes } from '@/hooks/useGear';

export const GearList = () => {
  const { runningShoes, error, isLoading } = useRunningShoes();
  const activeRunningShoes = runningShoes.filter((shoe) => !shoe.date_retired);
  const retiredRunningShoes = runningShoes.filter((shoe) => shoe.date_retired);

  if (error) {
    return <div>Error: {error.message}</div>;
  }
  if (isLoading) {
    return <Loading />;
  }

  return (
    <>
      <section>
        {!isLoading && activeRunningShoes.length === 0 && (
          <EmptyGear activeOrRetired="active" />
        )}
      </section>
      <section>
        {!isLoading && retiredRunningShoes.length === 0 && (
          <EmptyGear activeOrRetired="retired" />
        )}
      </section>
    </>
  );
};
