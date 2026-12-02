import { PageTitle } from '@/components/PageTitle';
import { GearList } from '@/components/gear/GearList';

export function GearPage() {
  return (
    <>
      <PageTitle pageName="Gear" />
      <section className="mx-auto my-4 max-w-2xl flex-1 flex-col items-center justify-center gap-8 px-4">
        <h1 className="font-heading text-emphasis text-4xl tracking-tight">
          Gear
        </h1>
        <p className="text-muted-foreground text-sm">
          Shoes you can attach to runs later.
        </p>
        <GearList />
      </section>
    </>
  );
}
