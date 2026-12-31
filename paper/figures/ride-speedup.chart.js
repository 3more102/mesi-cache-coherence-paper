function buildOption(data) {
  const cores = data.map((row) => String(row.cores));
  const lower = data.map((row) => [String(row.cores), row.lower]);
  const width = data.map((row) => [String(row.cores), row.upper - row.lower]);
  const estimate = data.map((row) => row.speedup);
  function ratio(value) {
    return Number(value).toFixed(2) + '×';
  }
  return {
    title: [
      {
        text: 'RIDE reaches 1.96× on false sharing at 4–32 cores',
        subtext: 'V1 cycle speedup over the matched conventional directory'
      },
      {
        text: 'Think time 4; five paired seeds; 95% Student-t intervals; synthetic false-sharing workload'
      }
    ],
    tooltip: {
      trigger: 'axis',
      formatter: function (params) {
        if (!params) return '';
        const point = Array.isArray(params)
          ? params.find((item) => item.seriesName === 'RIDE speedup')
          : params;
        if (!point) return '';
        const row = data[point.dataIndex];
        return row.cores + ' cores<br>Speedup: ' + row.speedup.toFixed(4) +
          '×<br>95% CI: ' + row.lower.toFixed(4) + '–' +
          row.upper.toFixed(4) + '×';
      }
    },
    legend: {
      data: ['RIDE speedup', { name: '95% t interval', icon: 'square' }]
    },
    xAxis: { type: 'category', data: cores, name: 'Cores' },
    yAxis: { type: 'value', name: 'Cycle speedup (×)', scale: true },
    series: [
      {
        name: 'CI floor',
        type: 'line',
        data: lower,
        stack: 'ci',
        lineStyle: { opacity: 0 },
        areaStyle: { opacity: 0 },
        symbol: 'none',
        label: { show: true, formatter: function () { return ''; } },
        tooltip: { show: false }
      },
      {
        name: '95% t interval',
        type: 'line',
        data: width,
        stack: 'ci',
        lineStyle: { opacity: 0 },
        areaStyle: { opacity: 0.2, color: '#61A9BD' },
        itemStyle: { color: '#61A9BD' },
        symbol: 'none',
        label: { show: true, formatter: function () { return ''; } }
      },
      {
        name: 'RIDE speedup',
        type: 'line',
        data: estimate,
        showSymbol: true,
        symbolSize: 8,
        lineStyle: { width: 3, color: '#3C7686' },
        itemStyle: { color: '#3C7686' },
        label: {
          show: true,
          position: 'top',
          formatter: function (params) { return ratio(params.value); }
        }
      }
    ]
  };
}
