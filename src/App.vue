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
    
    <div v-else class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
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

const containerName = computed(() => {
  return metadata.value?.Name || 'Unknown'
})

const availabilityZone = computed(() => {
  return metadata.value?.AvailabilityZone || 'Unknown'
})

const targetGroup = computed(() => {
  return import.meta.env.VITE_TARGET_GROUP || 'Unknown'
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

onMounted(async () => {
  try {
    const response = await fetch('/ecs-metadata')
    if (!response.ok) {
      metadata.value = {
        TaskARN: 'arn:aws:ecs:us-east-1:123456789012:task/local-dev-12345678',
        Name: 'local-container',
        AvailabilityZone: 'local-dev'
      }
    } else {
      const text = await response.text()
      try {
        metadata.value = JSON.parse(text)
      } catch {
        metadata.value = {
          TaskARN: 'arn:aws:ecs:us-east-1:123456789012:task/local-dev-12345678',
          Name: 'local-container',
          AvailabilityZone: 'local-dev'
        }
      }
    }
  } catch (e) {
    metadata.value = {
      TaskARN: 'arn:aws:ecs:us-east-1:123456789012:task/local-dev-12345678',
      Name: 'local-container',
      AvailabilityZone: 'local-dev'
    }
  } finally {
    loading.value = false
  }
})
</script>
