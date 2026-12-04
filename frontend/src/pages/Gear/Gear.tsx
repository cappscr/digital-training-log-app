import { PageTitle } from '@/components/PageTitle';
import { GearList } from '@/components/gear/GearList';

export function GearPage() {
  return (
    <>
      <PageTitle pageName="Gear" />
      <section className="mx-auto my-4 flex max-w-3xl flex-1 flex-col justify-center gap-4">
        <div className="flex flex-col gap-2">
          <h1 className="font-heading text-emphasis text-4xl tracking-tight">
            Gear
          </h1>
          <p className="text-muted-foreground text-sm">
            Shoes you can attach to runs later.
          </p>
        </div>
        <GearList />
      </section>
    </>
  );
}
