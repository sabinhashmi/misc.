/* Single source of truth for everything written on the site — the HTML
   is rendered from this at build time, and the shack signs and chalk
   boards in the 3D scene are painted from it. Edit here only. */

export const site = {
  name: 'Sabin Hashmi',
  role: 'Particle physicist · ML & LLM inference',
  roots: 'Kerala, India',
  base: 'Kraków, Poland',
  email: 'sabinhashmii@gmail.com',
  github: 'https://github.com/sabinhashmi',
  linkedin: 'https://linkedin.com/in/sabinhashmi',
  cv: '/assets/sabin_hashmi_cv.pdf',
  status: 'Open to roles in LLM inference and ML systems',
  description: 'Sabin Hashmi — PhD particle physicist from Kerala. From real-time ML triggers at CERN\'s LHCb experiment to KV-cache optimisation for LLM inference. A walk along the Varkala cliff, 2013 to today.',
};

export const hero = {
  kicker: 'Sabin Hashmi — from Kerala, now in Kraków',
  title: ['A long walk', 'toward the light.'],
  lede: 'I\'m a particle physicist who now works on how large language models run. For ten years I\'ve looked for faint signals — first in collisions at CERN, now in tokens and caches. Walk the cliff with me; every café along the way is one chapter.',
  meta: [
    ['PhD', 'Particle physics, AGH Kraków'],
    ['CERN · LHCb', 'Real-time trigger ML, < 1 ms'],
    ['Huawei Research', 'vLLM · KV-cache, TTFT −25%'],
  ],
  cta: 'Begin the walk',
};

export const chapters = [
  {
    id: 'origin',
    years: '2013 – 2018',
    kicker: '01 — Origin',
    title: 'Learning how nature keeps its books.',
    lede: 'I left the Kerala coast to study physics across the border in Tamil Nadu — a five-year integrated master\'s that taught me to distrust easy answers and to love a clean measurement.',
    facts: [['Degree', 'Integrated M.Sc., Physics'], ['Where', 'Central University of Tamil Nadu'], ['Took away', 'Statistics, patience, first code']],
    board: { no: '01', name: 'Origin', place: 'Tamil Nadu', year: '2013', paint: '#2F6F6C' },
    chalk: ['TODAY · 2013', 'Physics, served slowly', 'M.Sc. · CUTN'],
    shack: { paint: '#3F7F7C', roof: 'thatch' },
  },
  {
    id: 'data',
    years: '2019 – 2020',
    kicker: '02 — The translation',
    title: 'Then I learned how machines read.',
    lede: 'A postgraduate diploma in data science in Bangalore. It turned out to be the translation layer between physics and software — the place where models stopped being equations and started being systems.',
    facts: [['Programme', 'PG Diploma, Data Science & Engineering'], ['Where', 'Great Lakes Institute, Bangalore'], ['Took away', 'ML practice, pipelines, production habits']],
    board: { no: '02', name: 'Data', place: 'Bangalore', year: '2019', paint: '#9A6B1F' },
    chalk: ['TODAY · 2019', 'Fresh models, daily', 'PG Dip · Great Lakes'],
    shack: { paint: '#C69A3E', roof: 'tile' },
  },
  {
    id: 'cern',
    years: '2020 – 2026',
    kicker: '03 — CERN · LHCb',
    title: 'Forty million collisions a second.',
    lede: 'A PhD with the LHCb experiment. I built the machine-learning trigger that decides, in under a millisecond, which collisions are worth keeping — and cut ghost tracks by about 90% without losing the rare decays we came for.',
    facts: [['Role', 'PhD researcher, AGH University of Kraków'], ['Built', 'Two-stage ML trigger · PyTorch → ONNX Runtime, C++'], ['Result', 'Ghost tracks −90% · latency < 1 ms'], ['Also', 'UT detector calibration, LSTM drift forecasting']],
    board: { no: '03', name: 'CERN', place: 'LHCb', year: '2020', paint: '#7A3A2E' },
    chalk: ['TODAY · 2020', 'Rare decays, kept', 'ghosts −90% · <1 ms'],
    shack: { paint: '#C27C6E', roof: 'thatch' },
  },
  {
    id: 'hsbc',
    years: '2022 – 2023',
    kicker: '04 — HSBC · Kraków',
    title: 'A year stress-testing other people\'s models.',
    lede: 'Between detector shifts I spent a year at HSBC validating anti-money-laundering and fraud models — checking that production systems held up across ten-plus risk scenarios, and building synthetic data to find where they would break.',
    facts: [['Role', 'Compliance Analyst, model validation'], ['Scope', '3 AML / fraud models · 10+ risk scenarios'], ['Built', 'Synthetic KYC and transaction generators']],
    board: { no: '04', name: 'HSBC', place: 'Kraków', year: '2022', paint: '#2E4E7A' },
    chalk: ['TODAY · 2022', 'Models, stress-tested', '3 systems · 10+ cases'],
    shack: { paint: '#4E6E9A', roof: 'tile' },
  },
  {
    id: 'huawei',
    years: '2025 – 2026',
    kicker: '05 — Huawei Research',
    title: 'The same problem, one scale up: tokens.',
    lede: 'At Huawei Research in Warsaw I worked inside vLLM, mostly on the KV-cache. A cache-blending approach cut time-to-first-token by 20–25% with little cost to quality, benchmarked from 7B to 671B parameters on distributed clusters.',
    facts: [['Role', 'Senior Algorithm Engineer, Warsaw'], ['Built', 'KV-cache blending in vLLM · TTFT −20–25%'], ['Scale', 'Mistral-7B · Qwen-70B · DeepSeek-V3 671B']],
    board: { no: '05', name: 'Huawei', place: 'Warsaw', year: '2025', paint: '#5E6B3A' },
    chalk: ['TODAY · 2025', 'First token, sooner', 'TTFT −25% · 671B'],
    shack: { paint: '#7D9468', roof: 'thatch' },
  },
];

export const now = {
  id: 'now',
  kicker: '06 — Now · the lighthouse',
  title: 'The light is on.',
  lede: 'With the PhD and the Huawei contract behind me, I\'m looking for the next team where careful, efficient inference matters — making large models faster, cheaper and more honest about what they cost to run. If that sounds like your work, write to me.',
  status: site.status,
};

export const record = {
  stats: [['90%', 'fewer ghost tracks at LHCb'], ['< 1 ms', 'trigger decision latency'], ['20–25%', 'faster time-to-first-token'], ['671B', 'largest model benchmarked']],
  publication: {
    text: 'Hashmi, S. (2022). Second Generation Machine Learning Based Algorithm for Long-lived Particles Reconstruction in Upgraded LHCb Experiment. Acta Physica Polonica B Proceedings Supplement 15, 3, 36.',
    note: 'Sole author',
  },
  education: [
    ['PhD, Particle Physics', 'AGH University of Kraków', '2020 – 2026'],
    ['PG Diploma, Data Science & Engineering', 'Great Lakes Institute, Bangalore', '2019 – 2020'],
    ['Integrated M.Sc., Physics', 'Central University of Tamil Nadu', '2013 – 2018'],
  ],
  toolkit: [
    ['Languages', ['Python', 'C++', 'SQL', 'Bash', 'ROOT']],
    ['ML & serving', ['PyTorch', 'ONNX Runtime', 'vLLM', 'LMCache', 'KV-cache optimisation']],
    ['Systems', ['Distributed inference', 'Profiling & benchmarking', 'Low-latency pipelines']],
    ['Infra', ['Docker', 'Podman', 'Kubernetes', 'Terraform', 'AWS', 'Azure', 'CI/CD']],
  ],
};
