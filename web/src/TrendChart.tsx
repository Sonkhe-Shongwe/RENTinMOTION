import { CartesianGrid, Line, LineChart, ReferenceLine, ResponsiveContainer, Tooltip, XAxis, YAxis } from "recharts";

export interface ChartPoint { id: string; label: string; value: number; range: string; previous?: number; previousRange?: string }

export default function TrendChart({ points, formatAxis, formatValue, choose, selected, ceiling, compare }: {
  points: ChartPoint[]; formatAxis: (value: number) => string; formatValue: (value: number) => string;
  choose: (id: string) => void; selected?: string; ceiling?: number; compare: boolean;
}) {
  const plotted = points.some(point => point.value > 0 || (point.previous ?? 0) > 0);
  return <div className="trend-plot">
    {!plotted && <p className="chart-empty">No activity for this measure in the selected period.</p>}
    <ResponsiveContainer width="100%" height="100%" minWidth={0}>
      <LineChart data={points} accessibilityLayer onClick={event => {
        if (event.activeLabel !== undefined) choose(String(event.activeLabel));
      }} margin={{ top: 10, right: 10, left: 0, bottom: 4 }}>
        <CartesianGrid vertical={false} stroke="var(--rg-rule)" />
        <XAxis dataKey="id" tickFormatter={id => points.find(point => point.id === id)?.label ?? id} tickLine={false} axisLine={false} minTickGap={18}
          tick={{ fill: "var(--rg-muted)", fontSize: 11 }} />
        <YAxis tickLine={false} axisLine={false} width={68} tick={{ fill: "var(--rg-muted)", fontSize: 11 }}
          tickFormatter={formatAxis} domain={[0, ceiling ?? "auto"]} allowDecimals={Boolean(ceiling)} />
        {selected && <ReferenceLine x={selected} stroke="var(--rg-active)" strokeOpacity={0.3} />}
        <Tooltip labelFormatter={id => points.find(point => point.id === id)?.range ?? id}
          formatter={(value, name, item) => [formatValue(Number(value)), name === "Prior" ? `Prior · ${item.payload.previousRange}` : "Selected"]}
          cursor={{ stroke: "var(--rg-rule)" }} wrapperStyle={{ outline: "none" }} />
        {compare && <Line name="Prior" dataKey="previous" stroke="var(--rg-muted)" strokeDasharray="6 4"
          strokeWidth={1.75} dot={false} activeDot={{ r: 4 }} isAnimationActive={false} />}
        <Line name="Selected" dataKey="value" stroke="var(--rg-active)" strokeWidth={2.8}
          dot={{ r: 3, fill: "var(--rg-surface)" }} activeDot={{ r: 5 }} isAnimationActive={false} />
      </LineChart>
    </ResponsiveContainer>
  </div>;
}
