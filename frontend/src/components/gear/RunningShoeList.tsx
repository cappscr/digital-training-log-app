import { Loading } from '@/components/Loading';
import { EmptyRunningShoes } from '@/components/gear/EmptyRunningShoes';
import { RunningShoeCard } from '@/components/gear/RunningShoeCard';
import { useRunningShoes } from '@/hooks/useRunningShoes';

export const RunningShoeList = () => {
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
      <section className="flex w-full">
        {!isLoading && activeRunningShoes.length === 0 && (
          <EmptyRunningShoes activeOrRetired="active" />
        )}
        {!isLoading && activeRunningShoes.length > 0 && (
          <div className="flex w-full flex-col gap-4">
            <h2 className="text-2xl font-bold">Active Running Shoes</h2>
            <div className="flex w-full flex-col gap-3">
              {activeRunningShoes.map((shoe) => (
                <RunningShoeCard key={shoe.id} runningShoe={shoe} />
              ))}
            </div>
          </div>
        )}
      </section>
      <section className="flex w-full">
        {!isLoading && retiredRunningShoes.length === 0 && (
          <EmptyRunningShoes activeOrRetired="retired" />
        )}
        {!isLoading && activeRunningShoes.length > 0 && (
          <div className="flex w-full flex-col gap-4">
            <h2 className="text-2xl font-bold">Retired Running Shoes</h2>
            <div className="flex w-full flex-col gap-3">
              {retiredRunningShoes.map((shoe) => (
                <RunningShoeCard key={shoe.id} runningShoe={shoe} />
              ))}
            </div>
          </div>
        )}
      </section>
    </>
  );
};
