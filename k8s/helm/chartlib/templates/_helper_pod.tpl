{{/*
Common definitions for pods created by deployment or statefulset
*/}}
{{- define "local.podSpec" }}
apiVersion: apps/v1
kind: {{ .kind }}
metadata:
  name: {{ include "local.fullname" . }}
  labels:
    {{- include "local.labels" . | nindent 4 }}
spec:
  {{- if not .Values.autoscaling.enabled }}
  {{- if hasKey .pod "replicas" }}
  replicas: {{ .pod.replicas }}
  {{- else if ne .kind "DaemonSet" }}
  replicas: 1
  {{- end }}
  {{- end }}
  {{- if or .pod.strategy (not (hasKey .pod "strategy")) }}
  {{- with .pod.strategy }}
  strategy:
    {{- toYaml . | nindent 4 }}
  {{- end }}
  {{- end }}
  selector:
    matchLabels:
      {{- include "local.selectorLabels" . | nindent 6 }}
  template:
    metadata:
      {{- with .pod.annotations }}
      annotations:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      labels:
        {{- include "local.selectorLabels" . | nindent 8 }}
    spec:
      {{- if hasKey .Values "imagePullSecrets" }}
      imagePullSecrets:
        {{- toYaml .Values.imagePullSecrets | nindent 8 }}
      {{- end }}
      {{- if and (hasKey .Values "serviceAccount") (or
        .Values.serviceAccount.enabled .Values.serviceAccount.create) }}
      serviceAccountName: {{ include "local.serviceAccountName" . }}
      {{- else }}
      automountServiceAccountToken: false
      {{- end }}
      {{- if hasKey .pod "hostUsers" }}
      hostUsers: {{ .pod.hostUsers }}
      {{- else if and (not (hasKey .pod "hostNetwork"))
        (or (not (hasKey .pod "podSecurityContext"))
        (not (hasKey .pod.podSecurityContext "runAsUser"))) }}
      hostUsers: false
      {{- end }}
      {{- if (hasKey .pod "podSecurityContext") }}
        {{- $podctx := .pod.podSecurityContext -}}
        {{- if (hasKey $podctx "runAsUser") -}}
          {{- if not (hasKey $podctx "runAsGroup") -}}
            {{- $_ := set $podctx  "runAsGroup" (default $podctx.runAsUser
                $podctx.fsGroup) -}}
          {{- end }}
          {{- if not (hasKey $podctx "runAsNonRoot") -}}
            {{- $_ := set $podctx "runAsNonRoot" true -}}
          {{- end }}
	  {{- if not (hasKey .pod "securityContext") }}
	    {{- $_ := set .pod "securityContext" (dict
              "allowPrivilegeEscalation" false
              "capabilities" (dict "drop" (list "ALL"))) -}}
          {{- end }}
        {{- end }}
        {{- if hasKey $podctx "fsGroup" -}}
          {{ if not (hasKey $podctx "fsGroupChangePolicy") -}}
            {{- $_ := set $podctx  "fsGroupChangePolicy" "OnRootMismatch" -}}
          {{- end }}
        {{- end }}
      securityContext:
        {{- toYaml $podctx | nindent 8 }}
      {{- end }}
      containers:
        - name: {{ .Chart.Name }}
          {{- if hasKey .pod "command" }}
          command:
            {{- toYaml .pod.command | nindent 12 }}
          {{- end }}
          {{- if hasKey .pod "args" }}
          args:
            {{- toYaml .pod.args | nindent 12 }}
          {{- end }}
          {{- if or (hasKey .pod "env") (hasKey .pod "xenv") }}
          env:
          {{- end }}
          {{- if (hasKey .pod "env") }}
          {{- range $name, $value := .pod.env }}
          - { name: {{ $name | upper -}}, value: "{{ $value }}" }
          {{- end }}
          {{- end }}
          {{- if (hasKey .pod "xenv") }}
          {{- toYaml .pod.xenv | nindent 10 }}
          {{- end }}
          {{- if (hasKey .pod "securityContext") }}
            {{- $ctx := .pod.securityContext -}}
            {{- if not (hasKey $ctx "allowPrivilegeEscalation") -}}
              {{- $_ := set $ctx  "allowPrivilegeEscalation" false -}}
            {{- end }}
          securityContext:
            {{- toYaml $ctx | nindent 12 }}
          {{- end }}
          image: "{{ .Values.image.repository }}:{{ .Values.image.tag | default .Chart.AppVersion }}"
          imagePullPolicy: {{ .Values.image.pullPolicy }}
          {{- if hasKey .pod "containerPorts" }}
          ports:
            {{- toYaml .pod.containerPorts | nindent 12 }}
          {{- end }}
          {{- if hasKey .Values "livenessProbe" }}
          livenessProbe:
            {{- toYaml .Values.livenessProbe | nindent 12 }}
          {{- end }}
          {{- if hasKey .Values "readinessProbe" }}
          readinessProbe:
            {{- toYaml .Values.readinessProbe | nindent 12 }}
          {{- end }}
          {{- if hasKey .pod "resources" }}
          resources:
            {{- toYaml .pod.resources | nindent 12 }}
          {{- end }}
          {{- if hasKey .Values "volumeMounts" }}
          volumeMounts:
            {{- toYaml .Values.volumeMounts | nindent 12 }}
          {{- end }}
      {{- if hasKey .pod "initContainers" }}
      initContainers:
        {{- toYaml .pod.initContainers | nindent 8 }}
      {{- end }}
      {{- if hasKey .pod "dnsConfig" }}
      dnsConfig:
        {{- toYaml .pod.dnsConfig | nindent 8 }}
      {{- end }}
      {{- if hasKey .pod "dnsPolicy" }}
      dnsPolicy: {{ .pod.dnsPolicy }}
      {{- end }}
      {{- if hasKey .pod "hostNetwork" }}
      {{- if .pod.hostNetwork }}
      hostNetwork: true
      {{- end }}
      {{- end }}
      {{- if hasKey .pod "hostAliases" }}
      hostAliases:
        {{- toYaml .pod.hostAliases | nindent 8 }}
      {{- end }}
      {{- if hasKey .pod "hostname" }}
      hostname: {{ .pod.hostname }}
      {{- end }}
      {{- if hasKey .pod "hostPID" }}
      hostPID: {{ .pod.hostPID }}
      {{- end }}
      {{- if hasKey .pod "nodeSelector" }}
      nodeSelector:
        {{- toYaml .pod.nodeSelector | nindent 8 }}
      {{- end }}
      {{- if hasKey .pod "pid" }}
      pid: {{ .pod.pid }}
      {{- end }}
      {{- if hasKey .pod "affinity" }}
      affinity:
        {{- toYaml .pod.affinity | nindent 8 }}
      {{- end }}
      {{- if hasKey .pod "terminationGracePeriodSeconds" }}
      terminationGracePeriodSeconds: {{ .pod.terminationGracePeriodSeconds }}
      {{- end }}
      {{- if hasKey .pod "tolerations" }}
      tolerations:
        {{- toYaml .pod.tolerations | nindent 8 }}
      {{- end }}
      {{- if hasKey .Values "volumes" }}
      volumes:
        {{- toYaml .Values.volumes | nindent 8 }}
      {{- end }}
{{- end }}
