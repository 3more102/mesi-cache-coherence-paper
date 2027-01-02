function buildOption(data) {
  const cores = data.map((row) => String(row.cores));
  function percent(value) {
    return Number(value).toFixed(0) + '%';
  }
  return {
    title: [
      {
        text: 'Queued requests drive rider use on false sharing',
        subtext: 'Padded false sharing is a zero-rider control'
      },
      {
        text: 'V1, think time 4; five seeds; 95% Student-t intervals in tooltips; share of operations'
      }
    ],
    tooltip: {
      trigger: 'axis',
      formatter: function (params) {
        if (!params) return '';
        const point = Array.isArray(params) ? params[0] : params;
        if (!point) return '';
        const row = data[point.dataIndex];
        return row.cores + ' cores<br>False sharing: ' +
          (row.false_sharing * 100).toFixed(2) + '% (' +
          (row.false_lower * 100).toFixed(2) + '–' +
          (row.false_upper * 100).toFixed(2) + '%)<br>Padded control: ' +
          (row.padded * 100).toFixed(2) + '% (' +
          (row.padded_lower * 100).toFixed(2) + '–' +
          (row.padded_upper * 100).toFixed(2) + '%)';
      }
    },
    legend: { data: ['False sharing', 'Padded control'] },
    xAxis: { type: 'category', data: cores, name: 'Cores' },
    yAxis: {
      type: 'value',
      name: 'Operations completed as riders (%)',
      min: 0,
      max: 70,
      axisLabel: { formatter: function (value) { return percent(value); } }
    },
    series: [
      {
        name: 'False sharing',
        type: 'bar',
        data: data.map((row) => row.false_sharing * 100),
        itemStyle: { color: '#61A9BD' },
        label: {
          show: true,
          position: 'top',
          formatter: function (params) { return percent(params.value); }
        }
      },
      {
        name: 'Padded control',
        type: 'bar',
        data: data.map((row) => row.padded * 100),
        itemStyle: { color: '#CED14E' },
        label: {
          show: true,
          position: 'top',
          formatter: function (params) { return percent(params.value); }
        }
      }
    ]
  };
}
