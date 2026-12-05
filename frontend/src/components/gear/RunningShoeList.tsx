import { useState } from 'react';
import { ChevronDownIcon, ChevronUpIcon } from 'lucide-react';
import {
  Collapsible,
  CollapsibleContent,
  CollapsibleTrigger,
} from '@/components/ui/collapsible';
import { Loading } from '@/components/Loading';
import { EmptyRunningShoes } from '@/components/gear/EmptyRunningShoes';
import { RunningShoeCard } from '@/components/gear/RunningShoeCard';
import { useRunningShoes } from '@/hooks/useRunningShoes';

export const RunningShoeList = () => {
  const { runningShoes, error, isLoading } = useRunningShoes();
  const activeRunningShoes = runningShoes
    .filter((shoe) => !shoe.date_retired)
    .sort((a, b) => {
      if (!a.date_first_used && !b.date_first_used) return 0;
      if (!a.date_first_used) return 1;
      if (!b.date_first_used) return -1;
      return (
        new Date(b.date_first_used).getTime() -
        new Date(a.date_first_used).getTime()
      );
    });
  const retiredRunningShoes = runningShoes
    .filter((shoe) => shoe.date_retired !== null)
    .sort(
      (a, b) =>
        new Date(b.date_retired!).getTime() -
        new Date(a.date_retired!).getTime(),
    );
  const [isRetiredRunningShoesOpen, setIsRetiredRunningShoesOpen] =
    useState(true);

  if (error) {
    return <div>Error: {error.message}</div>;
  }
  if (isLoading) {
    return <Loading />;
  }

  return (
    <>
      <section className="mt-4 flex w-full">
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
      <section className="mt-8 flex w-full">
        {!isLoading && retiredRunningShoes.length === 0 && (
          <EmptyRunningShoes activeOrRetired="retired" />
        )}
        {!isLoading && activeRunningShoes.length > 0 && (
          <Collapsible
            open={isRetiredRunningShoesOpen}
            onOpenChange={setIsRetiredRunningShoesOpen}
            className="flex w-full flex-col gap-4"
          >
            <CollapsibleTrigger
              render={
                <div className="flex w-full items-center justify-between">
                  <h2 className="text-2xl font-bold">Retired Running Shoes</h2>
                  {isRetiredRunningShoesOpen ? (
                    <ChevronUpIcon className="h-6 w-6" />
                  ) : (
                    <ChevronDownIcon className="h-6 w-6" />
                  )}
                </div>
              }
            />
            <CollapsibleContent className="flex w-full flex-col gap-3">
              {retiredRunningShoes.map((shoe) => (
                <RunningShoeCard key={shoe.id} runningShoe={shoe} />
              ))}
            </CollapsibleContent>
          </Collapsible>
        )}
      </section>
    </>
  );
};
