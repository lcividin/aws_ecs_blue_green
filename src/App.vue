<template>
  <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
    <h1 class="text-4xl font-bold text-center text-gray-800 mb-8">
      ECS Deployment Info
    </h1>
 
    <div v-if="loading" class="text-center py-8 text-xl text-gray-600">
      Loading metadata...
    </div>

    <div v-else-if="error" class="text-center py-8 text-xl text-red-600">
      Error: {{ error }}
    </div>

    <div v-else class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
      <div 
        class="bg-white rounded-lg p-6 shadow-lg border-2 transition-all hover:shadow-xl"
        :class="targetGroupClass"
      >
        <h2 class="text-xs font-semibold text-gray-600 uppercase tracking-wider mb-2">
          Target Group
        </h2>
        <p class="text-xl font-bold text-gray-900 break-all">
          {{ targetGroup }}
        </p>
      </div>

      <div class="bg-white rounded-lg p-6 shadow-lg border-2 border-gray-200 transition-all hover:shadow-xl">
        <h2 class="text-xs font-semibold text-gray-600 uppercase tracking-wider mb-2">
          Service Name
        </h2>
        <p class="text-xl font-bold text-gray-900 break-all">
          {{ serviceName }}
        </p>
      </div>

      <div class="bg-white rounded-lg p-6 shadow-lg border-2 border-gray-200 transition-all hover:shadow-xl">
        <h2 class="text-xs font-semibold text-gray-600 uppercase tracking-wider mb-2">
          Task ID
        </h2>
        <p class="text-xl font-bold text-gray-900 break-all">
          {{ taskId }}
        </p>
      </div>

      <div class="bg-white rounded-lg p-6 shadow-lg border-2 border-gray-200 transition-all hover:shadow-xl">
        <h2 class="text-xs font-semibold text-gray-600 uppercase tracking-wider mb-2">
          Availability Zone
        </h2>
        <p class="text-xl font-bold text-gray-900 break-all">
          {{ availabilityZone }}
        </p>
      </div>

      <div class="bg-white rounded-lg p-6 shadow-lg border-2 border-gray-200 transition-all hover:shadow-xl">
        <h2 class="text-xs font-semibold text-gray-600 uppercase tracking-wider mb-2">
          Container Name
        </h2>
        <p class="text-xl font-bold text-gray-900 break-all">
          {{ containerName }}
        </p>
      </div>

      <div class="bg-white rounded-lg p-6 shadow-lg border-2 border-gray-200 transition-all hover:shadow-xl">
        <h2 class="text-xs font-semibold text-gray-600 uppercase tracking-wider mb-2">
          Cluster
        </h2>
        <p class="text-xl font-bold text-gray-900 break-all">
          {{ cluster }}
        </p>
      </div>
    </div>
  </div>
</template>

<script setup>
import { ref, onMounted, computed } from 'vue'

const loading = ref(true)
const error = ref(null)
const metadata = ref(null)

const taskId = computed(() => {
  if (!metadata.value) return 'Unknown'
  const arn = metadata.value.TaskARN || ''
  return arn.split('/').pop() || 'Unknown'
})

const serviceName = computed(() => {
  if (metadata.value?.ServiceName) return metadata.value.ServiceName
 
  if (metadata.value?.Group) {
    const parts = metadata.value.Group.split(':')
    if (parts.length > 1) return parts[1]
  }
 
  return 'Unknown'
})

const containerName = computed(() => {
  if (metadata.value?.Name) return metadata.value.Name
  if (metadata.value?.Containers?.[0]?.Name) return metadata.value.Containers[0].Name
  return 'Unknown'
})

const availabilityZone = computed(() => {
  return metadata.value?.AvailabilityZone || 'Unknown'
})

const cluster = computed(() => {
  if (!metadata.value?.Cluster) return 'Unknown'
  const arn = metadata.value.Cluster
  return arn.split('/').pop() || arn
})

const targetGroup = computed(() => {
  return window.ENV?.TARGET_GROUP || 'Unknown'
})

const targetGroupClass = computed(() => {
  const group = targetGroup.value.toLowerCase()
  if (group.includes('blue')) {
    return 'border-blue-500 bg-gradient-to-br from-white to-blue-50'
  }
  if (group.includes('green')) {
    return 'border-green-500 bg-gradient-to-br from-white to-green-50'
  }
  return 'border-gray-200'
})

async function fetchMetadata() {
  const v4Uri = window.ENV?.ECS_CONTAINER_METADATA_URI_V4

  if (v4Uri) {
    try {
      const response = await fetch(`${v4Uri}/task`)
      if (response.ok) {
        return await response.json()
      }
    } catch (e) {
      console.warn('v4 metadata failed:', e)
    }
  }

  try {
    const response = await fetch('http://169.254.170.2/v2/metadata')
    if (response.ok) {
      return await response.json()
    }
  } catch (e) {
    console.warn('v2 metadata failed:', e)
  }

  try {
    const response = await fetch('/ecs-metadata')
    if (response.ok) {
      const text = await response.text()
      return JSON.parse(text)
    }
  } catch (e) {
    console.warn('nginx proxy metadata failed:', e)
  }

  return null
}

onMounted(async () => {
  try {
    const data = await fetchMetadata()
 
    if (data) {
      metadata.value = data
      console.log('ECS Metadata:', data)
    } else {
      console.log('Using local dev fallback')
      metadata.value = {
        TaskARN: 'arn:aws:ecs:ap-southeast-2:123456789012:task/local-cluster/local-dev-12345678',
        Cluster: 'arn:aws:ecs:ap-southeast-2:123456789012:cluster/local-cluster',
        ServiceName: 'local-service',
        AvailabilityZone: 'local-dev',
        Name: 'local-container',
        Containers: [{ Name: 'local-container' }]
      }
    }
  } catch (e) {
    console.error('Metadata fetch error:', e)
    error.value = e.message

    metadata.value = {
      TaskARN: 'arn:aws:ecs:ap-southeast-2:123456789012:task/local-cluster/local-dev-12345678',
      Cluster: 'arn:aws:ecs:ap-southeast-2:123456789012:cluster/local-cluster',
      ServiceName: 'local-service',
      AvailabilityZone: 'local-dev',
      Name: 'local-container',
      Containers: [{ Name: 'local-container' }]
    }
  } finally {
    loading.value = false
  }
})
</script>
