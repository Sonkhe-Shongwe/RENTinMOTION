import { Bar, BarChart, CartesianGrid, Rectangle, ResponsiveContainer, Tooltip, XAxis, YAxis } from "recharts";

export interface ChartPoint { label: string; value: number }

export default function TrendChart({ points, format, choose, selected, ceiling }: {
  points: ChartPoint[]; format: (value: number) => string; choose: (label: string) => void; selected?: string; ceiling?: number;
}) {
  const plotted = points.some(point => point.value > 0);
  return <div className="trend-plot">
    {!plotted && <p className="chart-empty">No activity for this measure in the selected period.</p>}
    <ResponsiveContainer width="100%" height="100%" minWidth={0}>
      <BarChart data={points} accessibilityLayer onClick={event => {
        if (event.activeLabel !== undefined) choose(String(event.activeLabel));
      }} margin={{ top: 10, right: 10, left: 0, bottom: 4 }}>
        <CartesianGrid vertical={false} stroke="var(--rg-rule)" />
        <XAxis dataKey="label" tickLine={false} axisLine={false} minTickGap={18}
          tick={{ fill: "var(--rg-muted)", fontSize: 11 }} />
        <YAxis tickLine={false} axisLine={false} width={68} tick={{ fill: "var(--rg-muted)", fontSize: 11 }}
          tickFormatter={format} domain={[0, ceiling ?? "auto"]} allowDecimals={Boolean(ceiling)} />
        <Tooltip formatter={value => [format(Number(value)), "Value"]}
          cursor={{ fill: "var(--rg-hover)" }} wrapperStyle={{ outline: "none" }} />
        <Bar dataKey="value" fill="var(--rg-primary-hover)" activeBar={{ fill: "var(--rg-active)" }}
          shape={props => <Rectangle {...props} fill={props.payload?.label === selected ? "var(--rg-active)" : "var(--rg-primary-hover)"} />}
          maxBarSize={42} radius={[4, 4, 0, 0]} isAnimationActive={false} />
      </BarChart>
    </ResponsiveContainer>
  </div>;
}
