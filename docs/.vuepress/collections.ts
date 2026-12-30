import { defineCollection, defineCollections } from 'vuepress-theme-plume'

const aiSidebar = [
  {
    text: '开始',
    collapsed: false,
    items: [
      { text: '总览 · 为什么是 TG-boot', link: '/ai/' },
      { text: '设计动机', link: '/ai/why/' },
      { text: '让 AI 启动项目', link: '/ai/quickstart/' },
    ],
  },
  {
    text: '理解框架',
    collapsed: false,
    items: [
      { text: '架构与边界', link: '/ai/architecture/' },
      { text: '模块地图', link: '/ai/modules/' },
      { text: '多端中台 · uniapp', link: '/ai/uniapp-middle-platform/' },
      { text: '跨模块契约', link: '/ai/contracts/' },
    ],
  },
  {
    text: '动手实践',
    collapsed: false,
    items: [
      { text: 'AI 协作工作流', link: '/ai/ai-workflow/' },
      { text: '实操 · 新增一个模块', link: '/ai/practice/' },
      { text: '质量与上线', link: '/ai/quality/' },
    ],
  },
  {
    text: '资料',
    collapsed: false,
    items: [
      { text: '深度手册索引', link: '/ai/reference/' },
    ],
  },
]

const communitySidebar = [
  {
    text: '总览',
    collapsed: false,
    items: [
      { text: '通用共识项目', link: '/community/' },
    ],
  },
  {
    text: '白皮书',
    collapsed: false,
    items: [
      { text: '机制总览', link: '/community/whitepaper/' },
      { text: '执行与边界', link: '/community/whitepaper/execution/' },
    ],
  },
  {
    text: '项目与价值',
    collapsed: false,
    items: [
      { text: '明星项目', link: '/community/projects/' },
      { text: '如何实现资本向善', link: '/community/capital-for-good/' },
      { text: '共创财富后转公益', link: '/community/wealth-to-public/' },
      { text: '重塑价值', link: '/community/value-reset/' },
      { text: '共识经济新风口', link: '/community/consensus-economy/' },
    ],
  },
]

const aiConfig = defineCollection({
  type: 'doc',
  dir: 'ai',
  title: 'AI 编程框架',
  linkPrefix: '/ai',
  sidebar: aiSidebar,
})

const communityConfig = defineCollection({
  type: 'doc',
  dir: 'community',
  title: '通用共识项目',
  linkPrefix: '/community',
  sidebar: communitySidebar,
})

const zhTgBootItems = [
  { text: '总览', link: '/dev/tg-boot/' },
  { text: 'AI 编码规范', link: '/dev/tg-boot/agents/' },
  { text: '运维说明', link: '/dev/tg-boot/ops/' },
  { text: '跨模块协作', link: '/dev/tg-boot/cross-module-collaboration/' },
  { text: '架构测试门禁', link: '/dev/tg-boot/architecture-tests/' },
  { text: '树-图架构', link: '/dev/tg-boot/tree-graph-architecture/' },
  { text: 'starter-module', link: '/dev/tg-boot/starter-module/' },
  { text: 'runner', link: '/dev/tg-boot/runner/' },
  { text: 'plugins', link: '/dev/tg-boot/plugins/' },
  { text: 'components · 总览', link: '/dev/tg-boot/components/' },
  { text: 'common', link: '/dev/tg-boot/components/common/' },
  { text: 'system', link: '/dev/tg-boot/components/system/' },
  { text: 'trade', link: '/dev/tg-boot/components/trade/' },
  { text: 'distribution', link: '/dev/tg-boot/components/distribution/' },
  { text: 'verification', link: '/dev/tg-boot/components/verification/' },
  { text: 'wechat', link: '/dev/tg-boot/components/wechat/' },
  { text: 'file', link: '/dev/tg-boot/components/file/' },
  { text: 'cms', link: '/dev/tg-boot/components/cms/' },
  { text: 'im', link: '/dev/tg-boot/components/im/' },
  { text: 'excel', link: '/dev/tg-boot/components/excel/' },
  { text: 'ocr', link: '/dev/tg-boot/components/ocr/' },
  { text: 'sms', link: '/dev/tg-boot/components/sms/' },
  { text: 'business · 总览', link: '/dev/tg-boot/business/' },
  { text: 'customer', link: '/dev/tg-boot/business/customer/' },
  { text: 'dating', link: '/dev/tg-boot/business/dating/' },
  { text: 'tg-manage-vue', link: '/dev/tg-boot/frontend-tg-manage-vue/' },
]

const enTgBootItems = [
  { text: 'Overview', link: '/en/dev/tg-boot/' },
  { text: 'AI Coding Guide', link: '/en/dev/tg-boot/agents/' },
  { text: 'Operations', link: '/en/dev/tg-boot/ops/' },
  { text: 'Cross-Module Collaboration', link: '/en/dev/tg-boot/cross-module-collaboration/' },
  { text: 'Architecture Tests', link: '/en/dev/tg-boot/architecture-tests/' },
  { text: 'Tree-Graph Architecture', link: '/en/dev/tg-boot/tree-graph-architecture/' },
  { text: 'starter-module', link: '/en/dev/tg-boot/starter-module/' },
  { text: 'runner', link: '/en/dev/tg-boot/runner/' },
  { text: 'plugins', link: '/en/dev/tg-boot/plugins/' },
  { text: 'components · hub', link: '/en/dev/tg-boot/components/' },
  { text: 'common', link: '/en/dev/tg-boot/components/common/' },
  { text: 'system', link: '/en/dev/tg-boot/components/system/' },
  { text: 'trade', link: '/en/dev/tg-boot/components/trade/' },
  { text: 'distribution', link: '/en/dev/tg-boot/components/distribution/' },
  { text: 'verification', link: '/en/dev/tg-boot/components/verification/' },
  { text: 'wechat', link: '/en/dev/tg-boot/components/wechat/' },
  { text: 'file', link: '/en/dev/tg-boot/components/file/' },
  { text: 'cms', link: '/en/dev/tg-boot/components/cms/' },
  { text: 'im', link: '/en/dev/tg-boot/components/im/' },
  { text: 'excel', link: '/en/dev/tg-boot/components/excel/' },
  { text: 'ocr', link: '/en/dev/tg-boot/components/ocr/' },
  { text: 'sms', link: '/en/dev/tg-boot/components/sms/' },
  { text: 'business · hub', link: '/en/dev/tg-boot/business/' },
  { text: 'customer', link: '/en/dev/tg-boot/business/customer/' },
  { text: 'dating', link: '/en/dev/tg-boot/business/dating/' },
  { text: 'tg-manage-vue', link: '/en/dev/tg-boot/frontend-tg-manage-vue/' },
]

const zhDevConfig = defineCollection({
  type: 'doc',
  dir: 'dev',
  title: '深度手册',
  linkPrefix: '/dev',
  sidebar: [
    {
      text: 'TG-boot',
      collapsed: false,
      items: zhTgBootItems,
    },
    {
      text: '共识算法',
      collapsed: false,
      items: [
        {
          text: '基于时间特性的共识算法设计（V1）',
          link: '/dev/consensus/time-based-consensus-design/',
        },
      ],
    },
    { text: 'EXCEL 导入导出模块', link: '/dev/excel.md' },
  ],
})

const modelsConfig = defineCollection({
  type: 'doc',
  dir: 'models',
  title: '自研大模型',
  linkPrefix: '/models',
  sidebar: [
    {
      text: '自研大模型',
      collapsed: false,
      items: [
        { text: '总览', link: '/models/' },
        { text: '突触场 AI', link: '/models/synapse-field/' },
      ],
    },
  ],
})

const blockchainConfig = defineCollection({
  type: 'doc',
  dir: 'blockchain',
  title: '区块链核心',
  linkPrefix: '/blockchain',
  sidebar: [
    {
      text: '区块链核心',
      collapsed: false,
      items: [
        { text: '总览', link: '/blockchain/' },
        { text: '时间长河共识算法（TRC 落地版）', link: '/blockchain/trc/' },
        { text: 'GC 份额、股本与贡献点', link: '/blockchain/gc/' },
      ],
    },
  ],
})

export const zhCollections = defineCollections([aiConfig, modelsConfig, communityConfig, blockchainConfig, zhDevConfig])

const enAiConfig = defineCollection({
  type: 'doc',
  dir: 'ai',
  title: 'AI Framework',
  linkPrefix: '/ai',
  sidebar: [
    {
      text: 'English Edition',
      collapsed: false,
      items: [
        { text: 'Framework manual', link: '/en/dev/tg-boot/' },
        { text: 'AI coding rules', link: '/en/dev/tg-boot/agents/' },
        { text: 'Architecture tests', link: '/en/dev/tg-boot/architecture-tests/' },
        { text: 'Cross-module contracts', link: '/en/dev/tg-boot/cross-module-collaboration/' },
        { text: 'Multi-end platform', link: '/en/ai/uniapp-middle-platform/' },
      ],
    },
  ],
})

const enCommunityConfig = defineCollection({
  type: 'doc',
  dir: 'community',
  title: 'General Consensus',
  linkPrefix: '/community',
  sidebar: [
    {
      text: 'English Edition',
      collapsed: false,
      items: [
        { text: 'General Consensus guide', link: '/en/community/guide/' },
        { text: 'Consensus economy', link: '/en/community/consensus-economy/' },
      ],
    },
  ],
})

const enConfig = defineCollection({
  type: 'doc',
  dir: 'dev',
  title: 'Technical Documentation',
  linkPrefix: '/dev',
  sidebar: [
    {
      text: 'TG-boot',
      collapsed: false,
      items: enTgBootItems,
    },
    {
      text: 'Consensus Algorithms',
      collapsed: false,
      items: [
        {
          text: 'Time-Based Consensus Design (V1)',
          link: '/en/dev/consensus/time-based-consensus-design/',
        },
      ],
    },
    { text: 'Excel Import & Export', link: '/en/dev/excel/' },
  ],
})

const enModelsConfig = defineCollection({
  type: 'doc',
  dir: 'models',
  title: 'AI Models',
  linkPrefix: '/models',
  sidebar: [
    {
      text: 'AI Models',
      collapsed: false,
      items: [
        { text: 'Overview', link: '/en/models/' },
        { text: 'Synaptic Field AI', link: '/en/models/synapse-field/' },
      ],
    },
  ],
})

const enBlockchainConfig = defineCollection({
  type: 'doc',
  dir: 'blockchain',
  title: 'Blockchain Core',
  linkPrefix: '/blockchain',
  sidebar: [
    {
      text: 'Blockchain Core',
      collapsed: false,
      items: [
        { text: 'Overview', link: '/en/blockchain/' },
        { text: 'Time-River Consensus (TRC v4)', link: '/en/blockchain/trc/' },
      ],
    },
  ],
})

export const enCollections = defineCollections([enAiConfig, enModelsConfig, enCommunityConfig, enBlockchainConfig, enConfig])
