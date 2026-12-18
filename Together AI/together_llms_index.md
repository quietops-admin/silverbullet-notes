# Together AI docs — llms.txt index

Source: <https://docs.together.ai/llms.txt>

Total entries: 428

## docs  (218)

- **Quickstart** — Make your first request to Together AI in a few minutes.
  https://docs.together.ai/docs/quickstart.md
- **Set up your coding agent to build on Together AI** — Give your coding agent the context it needs to build on Together AI.
  https://docs.together.ai/docs/agent-skills.md
- **Power your coding agents with open models** — Use Together Link to drive Claude Code, Codex, OpenCode, Pi Code, Claude Desktop, and ChatGPT Desktop with models hosted by Together AI.
  https://docs.together.ai/docs/togetherlink.md
- **Recommended models** — Find a recommended model for each common inference use case.
  https://docs.together.ai/docs/inference/recommended-models.md
- **Overview** — Call 100+ open-source models with per-token pricing and no provisioning latency.
  https://docs.together.ai/docs/serverless/overview.md
- **Available models** — Browse the catalog of available models for instant inference.
  https://docs.together.ai/docs/serverless/models.md
- **Geo-specific inference** — Keep serverless inference processing in the United States through a geography-specific API endpoint.
  https://docs.together.ai/docs/serverless/geo-specific-inference.md
- **Rate limits** — Understand serverless performance, how to handle rate limits during high demand, and options for throughput guarantees.
  https://docs.together.ai/docs/serverless/rate-limits.md
- **Provisioned throughput** — Provisioned throughput reserves inference capacity for production workloads.
  https://docs.together.ai/docs/inference/provisioned-throughput.md
- **Overview** — Run inference on 100+ open-source models.
  https://docs.together.ai/docs/inference/overview.md
- **OpenAI compatibility** — Point your OpenAI Python or TypeScript client at Together AI to call open-source models without rewriting your app.
  https://docs.together.ai/docs/inference/openai-compatibility.md
- **Messages API** — Call Together AI models with the Anthropic Messages API through the Anthropic Python and TypeScript SDKs.
  https://docs.together.ai/docs/inference/messages-api.md
- **Responses API** — Call Together AI models with the OpenAI Responses API through the OpenAI Python and TypeScript SDKs.
  https://docs.together.ai/docs/inference/responses-api.md
- **Third-party integrations** — Use Together AI models through partner SDKs and integrations.
  https://docs.together.ai/docs/inference/sdk-integrations.md
- **Send chat completions** — Query chat models with single prompts, multi-turn conversations, and system prompts.
  https://docs.together.ai/docs/inference/chat/overview.md
- **Parameters** — The full list of parameters you can pass to the chat completions endpoint.
  https://docs.together.ai/docs/inference/chat/parameters.md
- **Structured outputs** — Use JSON mode to get structured outputs from supported chat models.
  https://docs.together.ai/docs/inference/chat/structured-outputs.md
- **Reasoning** — Use reasoning models that think step-by-step before answering.
  https://docs.together.ai/docs/inference/chat/reasoning.md
- **Prompt caching** — Together reuses previously processed prompt prefixes to lower input cost and time to first token.
  https://docs.together.ai/docs/inference/chat/prompt-caching.md
- **Log probabilities** — Return per-token log probabilities to measure model confidence and route low-confidence outputs to a stronger model.
  https://docs.together.ai/docs/inference/chat/logprobs.md
- **Function calling patterns** — Function calling lets LLMs respond with structured function names and arguments your application can execute.
  https://docs.together.ai/docs/inference/function-calling/overview.md
- **Call functions** — One tool call per response, covering simple and multiple-tool patterns.
  https://docs.together.ai/docs/inference/function-calling/single-call.md
- **Call functions in parallel** — Multiple tool calls in one response, covering parallel calls to the same tool and to different tools.
  https://docs.together.ai/docs/inference/function-calling/parallel.md
- **Agentic function calling patterns** — Tool use across multiple steps or conversation turns, covering multi-step and multi-turn agent loops.
  https://docs.together.ai/docs/inference/function-calling/agentic.md
- **Function calling best practices** — Design tools, write descriptions, and control tool selection so Together models call functions reliably.
  https://docs.together.ai/docs/inference/function-calling/best-practices.md
- **Text-to-image generation** — Generate images from text prompts.
  https://docs.together.ai/docs/inference/images/overview.md
- **Image-to-image generation** — Edit or transform an existing image by passing image_url (Kontext) or reference_images (FLUX.2 and Google models).
  https://docs.together.ai/docs/inference/images/reference-images.md
- **Image generation parameters** — Parameter reference for the images API: dimensions, quality control, base64 responses, safety checker, and troubleshooting.
  https://docs.together.ai/docs/inference/images/parameters.md
- **Generate videos** — Generate videos from text and image prompts.
  https://docs.together.ai/docs/inference/videos/overview.md
- **Reference images and keyframes** — Guide visual style with reference images and control specific frames in your video.
  https://docs.together.ai/docs/inference/videos/reference-and-keyframes.md
- **Audio input for videos** — Drive video generation with an audio file for lip sync, beat-matched motion, or narration.
  https://docs.together.ai/docs/inference/videos/audio-input.md
- **Video generation parameters** — Reference for video generation parameters, including guidance scale and quality control.
  https://docs.together.ai/docs/inference/videos/parameters.md
- **Use image inputs** — Run vision-language models on Together: pass images alongside text and get structured replies, transcripts, comparisons, or extracted data.
  https://docs.together.ai/docs/inference/vision/overview.md
- **Vision input modes** — Send local images, video URLs, or multiple images to a vision model in a single request.
  https://docs.together.ai/docs/inference/vision/inputs.md
- **Structured extraction with vision** — Combine image input with a JSON schema to extract typed data from screenshots, documents, and photos, or run OCR to pull text out of images.
  https://docs.together.ai/docs/inference/vision/structured-extraction.md
- **Vision-language function calling** — Combine image understanding with tool use on Together AI vision-language models.
  https://docs.together.ai/docs/inference/vision/function-calling.md
- **Transcribe audio** — Transcribe and translate audio into text.
  https://docs.together.ai/docs/inference/transcription/overview.md
- **Streaming transcription** — Use the real-time WebSocket API for low-latency, incremental speech-to-text.
  https://docs.together.ai/docs/inference/transcription/streaming.md
- **Transcribe over WebRTC** — Send microphone audio from a browser over WebRTC and receive transcripts as events in real time.
  https://docs.together.ai/docs/inference/transcription/webrtc.md
- **Audio translation** — Translate speech in any language into English text.
  https://docs.together.ai/docs/inference/transcription/translation.md
- **Voice activity detection** — Configure voice activity detection to control how speech segments are detected in real-time transcription.
  https://docs.together.ai/docs/inference/transcription/voice-activity-detection.md
- **Advanced transcription options** — Speaker diarization, word-level timestamps, response formats, async support, and best practices.
  https://docs.together.ai/docs/inference/transcription/features.md
- **Generate speech** — Generate speech audio from text with Together AI text-to-speech models.
  https://docs.together.ai/docs/inference/text-to-speech/overview.md
- **Text-to-speech streaming** — Stream audio over HTTP for low time-to-first-byte and access raw PCM bytes.
  https://docs.together.ai/docs/inference/text-to-speech/streaming.md
- **WebSocket API** — Stream text in and audio out over a single WebSocket connection for the lowest interactive latency.
  https://docs.together.ai/docs/inference/text-to-speech/websocket.md
- **WebRTC API** — Send text from a browser over WebRTC and play the generated speech as a live audio track.
  https://docs.together.ai/docs/inference/text-to-speech/webrtc.md
- **Rerank** — Reorder retrieved documents by relevance to a query for sharper search and RAG results.
  https://docs.together.ai/docs/inference/embeddings/rerank.md
- **Overview** — Run asynchronous inference workloads from a JSONL file, with a separate rate limit pool.
  https://docs.together.ai/docs/inference/batch/overview.md
- **Run a batch job** — Prepare a JSONL file, upload it, start a batch job, poll until it finishes, and retrieve results.
  https://docs.together.ai/docs/inference/batch/tutorial.md
- **Manage batch jobs** — Status, results, errors, and operational reference for the Together batch API.
  https://docs.together.ai/docs/inference/batch/manage.md
- **Overview** — Deploy a model for inference on dedicated GPUs.
  https://docs.together.ai/docs/dedicated-endpoints/overview.md
- **Quickstart** — Deploy a model on dedicated hardware in a few minutes.
  https://docs.together.ai/docs/dedicated-endpoints/quickstart.md
- **Concepts** — Understand the resource model and development workflow for dedicated model inference.
  https://docs.together.ai/docs/dedicated-endpoints/concepts.md
- **Pricing** — Billing and pricing details for dedicated model inference.
  https://docs.together.ai/docs/dedicated-endpoints/pricing.md
- **Supported models** — View the supported models you can deploy or fine-tune for dedicated model inference.
  https://docs.together.ai/docs/dedicated-endpoints/models.md
- **Upload a fine-tuned model** — Serve a fine-tuned model uploaded from your machine, Hugging Face, or S3.
  https://docs.together.ai/docs/dedicated-endpoints/custom-models.md
- **Upload a LoRA adapter** — Serve a custom LoRA adapter uploaded from Hugging Face or S3.
  https://docs.together.ai/docs/dedicated-endpoints/adapter.md
- **Choose a deployment profile** — Pick the hardware deployment profile that your model runs on.
  https://docs.together.ai/docs/dedicated-endpoints/configs.md
- **Manage endpoints and deployments** — Create, update, and delete resources for dedicated model inference.
  https://docs.together.ai/docs/dedicated-endpoints/manage.md
- **Configure autoscaling** — Autoscale a deployment between replica bounds, pick the right scaling metric, and stop idle deployments automatically.
  https://docs.together.ai/docs/dedicated-endpoints/scaling.md
- **Migrate from v1** — Move a dedicated endpoint from the v1 API to the v2 dedicated model inference resource model.
  https://docs.together.ai/docs/dedicated-endpoints/migrate-from-v1.md
- **Overview** — Route traffic to a deployment, and explore strategies that change how traffic moves over time.
  https://docs.together.ai/docs/dedicated-endpoints/route-traffic.md
- **Split traffic across deployments** — Run multiple deployments on one endpoint and split requests between them by weight.
  https://docs.together.ai/docs/dedicated-endpoints/split-traffic.md
- **Start a rollout** — Shift traffic to a new deployment on the same endpoint.
  https://docs.together.ai/docs/dedicated-endpoints/rollouts.md
- **Gate rollouts with metrics** — Pause a canary rollout automatically when the new deployment regresses.
  https://docs.together.ai/docs/dedicated-endpoints/rollout-metric-gates.md
- **Run an A/B test** — Compare a candidate deployment against a baseline on live traffic.
  https://docs.together.ai/docs/dedicated-endpoints/ab-tests.md
- **Run a shadow experiment** — Mirror a sampled fraction of endpoint traffic to a target deployment without affecting the client response.
  https://docs.together.ai/docs/dedicated-endpoints/shadow-experiments.md
- **Send requests** — After deploying a model, send requests using the shared inference API.
  https://docs.together.ai/docs/dedicated-endpoints/requests.md
- **Metrics and dashboards** — Monitor endpoint and deployment metrics using the Together AI console, Grafana, or the Prometheus-compatible metrics endpoint.
  https://docs.together.ai/docs/dedicated-endpoints/monitoring.md
- **Run your own Grafana** — Scrape dedicated endpoint metrics into your own Prometheus and Grafana, import the prebuilt dashboard, and alert on errors.
  https://docs.together.ai/docs/dedicated-endpoints/grafana.md
- **Overview** — Deploy your own containers on Together's managed GPU infrastructure with automatic scaling, job queues, and built-in observability.
  https://docs.together.ai/docs/dedicated-container-inference.md
- **Quickstart** — Deploy your first container with dedicated container inference and send it a job through the managed queue in 20 minutes.
  https://docs.together.ai/docs/containers-quickstart.md
- **Image generation with FLUX.2** — Deploy a FLUX.2 image generation model on Together's managed GPU infrastructure with dedicated container inference.
  https://docs.together.ai/docs/dedicated-containers-image.md
- **Video generation with Wan 2.1** — Deploy a multi-GPU video generation model on Together's managed GPU infrastructure using dedicated containers.
  https://docs.together.ai/docs/dedicated-containers-video.md
- **Serve an OpenAI-compatible endpoint** — Deploy a custom model behind an OpenAI-compatible endpoint using dedicated containers.
  https://docs.together.ai/docs/dedicated-containers-openai.md
- **Deploy a prebuilt vLLM image** — Serve a model from the stock vLLM Docker image with dedicated container inference.
  https://docs.together.ai/docs/dedicated-containers-vllm.md
- **Architecture** — Architecture, deployment lifecycle, and core concepts for dedicated container inference.
  https://docs.together.ai/docs/together-deployments.md
- **Request routing** — The dedicated container inference routing layer authenticates each request to your deployment and forwards it to a ready replica.
  https://docs.together.ai/docs/deployments-request-routing.md
- **Jig CLI** — Build, push, and deploy containers to Together's managed GPU infrastructure.
  https://docs.together.ai/docs/deployments-jig.md
- **Sprocket SDK** — Sprocket is a Python SDK for building inference workers that support both synchronous and asynchronous requests via Together's platform.
  https://docs.together.ai/docs/deployments-sprocket.md
- **Queue API** — Submit, monitor, and manage asynchronous jobs for your dedicated container inference deployments.
  https://docs.together.ai/docs/deployments-queue.md
- **Overview** — Train models on Together AI GPUs from a training loop you build with the Python SDK or the post-training cookbook.
  https://docs.together.ai/docs/post-training/overview.md
- **Supervised fine-tuning quickstart** — Run your first post-training session with supervised fine-tuning on instruction-following data, then download the trained weights.
  https://docs.together.ai/docs/post-training/quickstart-sft.md
- **Reinforcement learning with GRPO quickstart** — Train a model to solve grade-school math with GRPO, monitor the run, and retrieve the trained model.
  https://docs.together.ai/docs/post-training/quickstart-rl.md
- **Concepts** — Understand how a post-training run works, from model resources and sessions to checkpoints and deployment.
  https://docs.together.ai/docs/post-training/concepts.md
- **Supported models** — Look up the training limits, chat template behavior, and deployment options of every post-training base model.
  https://docs.together.ai/docs/post-training/supported-models.md
- **Pricing** — Estimate post-training GPU costs and see how per-minute billing, refunds on failure, and the minimum credit balance work.
  https://docs.together.ai/docs/post-training/pricing.md
- **Estimate rollout time and cost** — Estimate the time, GPU-hours, and cost of post-training rollouts for your model and workload.
  https://docs.together.ai/docs/post-training/rollout-estimator.md
- **Compare training methods** — Choose SFT, DPO, or GRPO based on the training data you can produce, and run methods in sequence.
  https://docs.together.ai/docs/post-training/training-methods.md
- **LoRA vs. full-weight training** — Choose between training a LoRA adapter and updating every model weight, and compare cost, limits, and deployment for each mode.
  https://docs.together.ai/docs/post-training/lora-vs-full-weight.md
- **Supervised fine-tuning** — Train a model on example responses with supervised fine-tuning, and use a loss mask to choose which tokens train.
  https://docs.together.ai/docs/post-training/sft.md
- **Direct preference optimization** — Train a model on preference pairs with direct preference optimization, run as a custom loss function.
  https://docs.together.ai/docs/post-training/dpo.md
- **Reinforcement learning with GRPO** — Train a model with group relative policy optimization, and write a reward function the model can learn from.
  https://docs.together.ai/docs/post-training/grpo.md
- **Multi-turn GRPO** — Multi-turn GRPO trains tool-use agents on whole episodes, where an environment responds to each action and scores the outcome.
  https://docs.together.ai/docs/post-training/multi-turn-environments.md
- **Loss functions** — Choose a built-in loss function, configure clipping and the KL penalty, or compute your own loss in PyTorch.
  https://docs.together.ai/docs/post-training/loss-functions.md
- **Post-training cookbook overview** — Run the post-training cookbook's ready-made recipes, or reuse its chat-template and sample helpers in your own training loop.
  https://docs.together.ai/docs/post-training/cookbook-overview.md
- **Run SFT recipes** — Run the cookbook's supervised fine-tuning recipes on No Robots, or train on your own conversations.
  https://docs.together.ai/docs/post-training/sft-recipes.md
- **Run DPO recipes** — Run the cookbook's direct preference optimization recipe on HelpSteer3, or train on your own preference pairs.
  https://docs.together.ai/docs/post-training/dpo-recipes.md
- **Run GRPO recipes** — Run the cookbook's single-turn GRPO recipes on a built-in dataset or your own dataset and reward, and tune how they sample, score, and train.
  https://docs.together.ai/docs/post-training/grpo-recipes.md
- **Run multi-turn GRPO recipes** — Write a cookbook environment for a tool-use agent and train on it with multi-turn GRPO, including async training.
  https://docs.together.ai/docs/post-training/multi-turn-recipes.md
- **Cookbook config reference** — Look up the type and default of every field on the post-training cookbook's GRPO, SFT, and DPO config classes.
  https://docs.together.ai/docs/post-training/cookbook.md
- **Write a training loop** — Write a custom training loop with the Together Python SDK, from a single step to batch training and sampling.
  https://docs.together.ai/docs/post-training/training-loop.md
- **Build samples and loss masks** — Align a sample's arrays with its target tokens, build samples by hand, and mask a chat conversation's prompt.
  https://docs.together.ai/docs/post-training/samples.md
- **Write a custom loss function** — Train toward your own objective with a PyTorch loss over the model's log-probabilities.
  https://docs.together.ai/docs/post-training/custom-loss-functions.md
- **Migrate from Tinker** — Run a Tinker training script on Together AI post-training by changing its import line.
  https://docs.together.ai/docs/post-training/migrate-from-tinker.md
- **Manage model resources** — Configure, create, attach to, inspect, and stop post-training model resources from the SDK or the console.
  https://docs.together.ai/docs/post-training/model-resources.md
- **Train multiple adapters on one base model** — Share one model resource across several adapter sessions to run a hyperparameter sweep for the cost of one base model.
  https://docs.together.ai/docs/post-training/multi-lora.md
- **Monitor training runs** — Watch a run in the console, and read the SFT, DPO, and GRPO metrics that show whether training is working.
  https://docs.together.ai/docs/post-training/monitoring.md
- **Evaluate models** — Score a baseline before training, watch validation during a run, and compare the trained candidates.
  https://docs.together.ai/docs/post-training/evaluate.md
- **Manage checkpoints** — Save inference and training checkpoints, download trained weights, resume or fork a run, and find checkpoints after a session ends.
  https://docs.together.ai/docs/post-training/checkpoints.md
- **Lifecycle, errors, and limits** — Look up the lifecycle states, timers, error codes, limits, and fixes for post-training model resources, sessions, and operations.
  https://docs.together.ai/docs/post-training/limits-and-errors.md
- **Deploy a checkpoint** — Deploy a trained model or LoRA adapter from an inference checkpoint to dedicated model inference.
  https://docs.together.ai/docs/post-training/deployment.md
- **Multi-LoRA deployment** — Attach adapters from post-training inference checkpoints to one dedicated deployment of their base model, and choose an adapter per request.
  https://docs.together.ai/docs/post-training/multi-lora-deployment.md
- **Prepare for FP4 inference** — Merge a trained LoRA adapter into its base model and quantize the result to FP4 for dedicated model inference.
  https://docs.together.ai/docs/post-training/prepare-for-fp4-inference.md
- **Overview** — Adapt a base model to a task by training it on your data.
  https://docs.together.ai/docs/fine-tuning/overview.md
- **Fine-tuning quickstart** — Prepare a conversational dataset, launch a LoRA job on Qwen3.5 9B, and evaluate the fine-tuned model.
  https://docs.together.ai/docs/fine-tuning/quickstart.md
- **Pricing** — Fine-tuning is billed per token processed at per-model rates for each training method and type.
  https://docs.together.ai/docs/fine-tuning/pricing.md
- **Data preparation** — Format your training file as JSONL or Parquet to match your task, then validate and upload.
  https://docs.together.ai/docs/fine-tuning/data-preparation.md
- **Supported models** — Every base model available for fine-tuning, with context length and batch size limits.
  https://docs.together.ai/docs/fine-tuning/supported-models.md
- **Bring your own model** — Fine-tune a Hugging Face model that isn't in the Together catalog.
  https://docs.together.ai/docs/fine-tuning/byom.md
- **Supervised fine-tuning** — Train a model on demonstration data with supervised fine-tuning (SFT).
  https://docs.together.ai/docs/fine-tuning/supervised.md
- **Preference fine-tuning** — Align a model with paired preferred and dispreferred responses using DPO.
  https://docs.together.ai/docs/fine-tuning/preference-tuning.md
- **LoRA vs. full fine-tuning** — Choose between LoRA and full fine-tuning, then tune LoRA's rank and target modules.
  https://docs.together.ai/docs/fine-tuning/lora-vs-full.md
- **Vision fine-tuning** — Fine-tune vision-language models on image and text data with Together AI.
  https://docs.together.ai/docs/fine-tuning/vision.md
- **Function-calling fine-tuning** — Train a model to invoke tools and structured functions reliably.
  https://docs.together.ai/docs/fine-tuning/function-calling.md
- **Reasoning fine-tuning** — Train a reasoning model on chain-of-thought data.
  https://docs.together.ai/docs/fine-tuning/reasoning.md
- **Monitor a fine-tuning job** — Poll job status, retrieve per-step loss and evaluation metrics, and stream training progress to Weights & Biases.
  https://docs.together.ai/docs/fine-tuning/monitoring.md
- **Early stopping** — Halt a fine-tuning job when validation loss stops improving.
  https://docs.together.ai/docs/fine-tuning/early-stopping.md
- **Troubleshooting fine-tuning jobs** — Diagnose failed or cancelled fine-tuning jobs, understand job timing, and resolve common errors.
  https://docs.together.ai/docs/fine-tuning/troubleshooting.md
- **Deploy a fine-tuned model** — Serve your fine-tuned model on a dedicated endpoint or download it for local inference.
  https://docs.together.ai/docs/fine-tuning/deployment.md
- **GPU clusters** — Provision dedicated multi-node GPU clusters for Kubernetes or Slurm workloads.
  https://docs.together.ai/docs/gpu-clusters-overview.md
- **GPU clusters quickstart** — Create a GPU cluster, connect to it, and run your first job on a GPU.
  https://docs.together.ai/docs/gpu-clusters-quickstart.md
- **Concepts** — Understand how nodes, Kubernetes, Slurm, storage, and preemptible compute fit together on a Together GPU cluster.
  https://docs.together.ai/docs/gpu-clusters-concepts.md
- **Pricing** — GPU clusters bill compute per GPU hour by capacity type, and storage per GiB per month.
  https://docs.together.ai/docs/gpu-clusters-billing.md
- **Manage GPU clusters** — Create, schedule, inspect, scale, and delete GPU clusters, and manage their storage and access, from the console, CLI, or SDKs.
  https://docs.together.ai/docs/gpu-clusters-management.md
- **Preemptible compute** — Run interruptible workloads on discounted preemptible GPU nodes in your cluster.
  https://docs.together.ai/docs/preemptible-compute.md
- **Automate cluster operations** — Create, scale, and delete GPU clusters from CI/CD pipelines, scripts, and cron jobs.
  https://docs.together.ai/docs/gpu-clusters-automation.md
- **Health checks** — Monitor GPU node health with active diagnostic tests and continuous passive monitoring.
  https://docs.together.ai/docs/health-checks.md
- **Node repair** — Restore unhealthy GPU nodes through automated recommendations or manual repair actions.
  https://docs.together.ai/docs/node-repair.md
- **Set up OIDC authentication** — Authenticate team members to a GPU cluster's Kubernetes API using your organization's identity provider.
  https://docs.together.ai/docs/cluster-oidc.md
- **Sign in to clusters with your Together account** — Use your Together account to run kubectl and SSH on a Together-managed OIDC cluster.
  https://docs.together.ai/docs/cluster-together-oidc.md
- **Slurm configuration** — Change your GPU cluster's Slurm configuration in Extra slurm.conf on Slinky v1.0, or in the Slurm ConfigMap on v0.1.
  https://docs.together.ai/docs/slurm-configuration.md
- **Slurm startup scripts** — Configure lifecycle hook scripts that run automatically at node startup, job start, and job completion.
  https://docs.together.ai/docs/slurm-startup-scripts.md
- **Run workloads on Kubernetes** — Deploy pods with persistent storage, run GPU workloads, and monitor them with Grafana on a Kubernetes GPU cluster.
  https://docs.together.ai/docs/kubernetes-workloads.md
- **Submit Slurm jobs** — Submit and manage Slurm jobs on a GPU cluster, run Jupyter on a GPU node, and troubleshoot common failures.
  https://docs.together.ai/docs/slurm.md
- **Cluster storage** — Understand storage types, persistence, and best practices for GPU clusters.
  https://docs.together.ai/docs/cluster-storage.md
- **Together Storage Accelerator** — Cache reads from object storage and Hugging Face Hub inside your GPU cluster.
  https://docs.together.ai/docs/storage-accelerator.md
- **ASTRA** — ASTRA is the distributed read-through cache that powers Together Storage Accelerator.
  https://docs.together.ai/docs/astra.md
- **Connect over SSH** — Reach your cluster's login, worker, and compute nodes with OIDC or key-based SSH.
  https://docs.together.ai/docs/gpu-clusters-ssh.md
- **Run nanochat on a GPU cluster** — Train Andrej Karpathy's end-to-end ChatGPT clone on an on-demand Together GPU cluster, then chat with it in your browser.
  https://docs.together.ai/docs/nanochat-on-gpu-clusters.md
- **Gang-schedule GPU jobs with Volcano** — Install the Volcano scheduler and run gang-scheduled GPU jobs on a Together Kubernetes cluster.
  https://docs.together.ai/docs/volcano-on-gpu-clusters.md
- **Queue GPU jobs with Kueue** — Install Kueue and gate GPU jobs on quota so a shared cluster admits work as capacity frees up.
  https://docs.together.ai/docs/kueue-on-gpu-clusters.md
- **Launch jobs with SkyPilot** — Install SkyPilot and launch AI workloads on a Together Kubernetes cluster.
  https://docs.together.ai/docs/skypilot-on-gpu-clusters.md
- **Code sandbox** — Run commands and code in isolated runtime environments built from Docker-image snapshots.
  https://docs.together.ai/docs/together-code-sandbox.md
- **Code sandbox legacy SDK** — Reference for the earlier code sandbox offering built on the CodeSandbox SDK.
  https://docs.together.ai/docs/together-code-sandbox-legacy.md
- **Manage your account** — Sign up for Together AI, get your API key, and manage your account settings.
  https://docs.together.ai/docs/account-management.md
- **Authentication** — Create, manage, and authenticate with project-scoped API keys.
  https://docs.together.ai/docs/api-keys-authentication.md
- **IAM model** — Understand how users, credentials, and resources are organized across the Together platform.
  https://docs.together.ai/docs/identity-access-management.md
- **Organizations** — Create and manage your Together organization, invite members, and configure billing.
  https://docs.together.ai/docs/organizations.md
- **Projects** — Create isolated workspaces to organize resources, manage team access, and scope API keys.
  https://docs.together.ai/docs/projects.md
- **Roles & permissions (RBAC)** — Understand organization and project role-based access control (RBAC), including the admin, developer, and editor roles, and what each can do across Together.
  https://docs.together.ai/docs/roles-permissions.md
- **Single sign-on (SSO)** — Connect your identity provider for secure, automated team access to Together.
  https://docs.together.ai/docs/sso.md
- **Privacy and security** — How Together handles your inputs, outputs, and account data, plus enterprise options for data residency and private networking.
  https://docs.together.ai/docs/privacy-and-security.md
- **Zero data retention** — Together's zero data retention policy and how to enable it.
  https://docs.together.ai/docs/zero-data-retention.md
- **Usage analytics** — Chart request, token, and error metrics for a project's inference traffic, split into serverless and dedicated usage.
  https://docs.together.ai/docs/usage-analytics.md
- **Notifications** — See what triggers each Together AI notification and who receives it.
  https://docs.together.ai/docs/notifications.md
- **Credits** — Understand credits and billing basics on Together AI.
  https://docs.together.ai/docs/billing-credits.md
- **Payment methods & invoices** — Managing payment cards, ACH transfers, viewing invoices, and updating billing details.
  https://docs.together.ai/docs/billing-payment-methods.md
- **Spend controls** — Manage Together AI spend with balance cut-offs, auto-recharge, spend alerts, cost attribution, and programmatic monitoring.
  https://docs.together.ai/docs/billing-spend-controls.md
- **Spend alerts** — Notify your admins when monthly organization or project spend reaches a share of an amount you set.
  https://docs.together.ai/docs/billing-spend-alerts.md
- **Cost analytics** — Track daily Together AI spend and billable units by product, line item, project, or API key.
  https://docs.together.ai/docs/billing-cost-analytics.md
- **Billing troubleshooting** — Resolve payment issues, understand charges, and manage billing problems.
  https://docs.together.ai/docs/billing-troubleshooting.md
- **Support** — Search the support portal, file a ticket, or reach the Together AI team by email, Slack, or Discord.
  https://docs.together.ai/docs/support.md
- **Overview** — Quickstarts and step-by-step guides for building with Together AI.
  https://docs.together.ai/docs/guides.md
- **Kimi K3 quickstart** — Call Kimi K3 on Together for long-horizon coding, vision-in-the-loop work, and deep reasoning.
  https://docs.together.ai/docs/kimi-k3-quickstart.md
- **GLM-5.3 quickstart** — Call GLM-5.3 and GLM-5.3 Flash on Together for long-horizon coding and agentic work.
  https://docs.together.ai/docs/glm-5.3-quickstart.md
- **DeepSeek V4 Pro quickstart** — Call DeepSeek V4 Pro on Together for hybrid reasoning, long-context, and tool-using workloads.
  https://docs.together.ai/docs/deepseek-v4-quickstart.md
- **GPT-OSS quickstart** — Call OpenAI's GPT-OSS 120B open-weight reasoning model on Together.
  https://docs.together.ai/docs/gpt-oss.md
- **FLUX quickstart** — Generate and edit images with the FLUX model family, including FLUX.2 and FLUX.1 Kontext.
  https://docs.together.ai/docs/quickstart-flux.md
- **Wan 2.7 quickstart** — Generate videos from text, images, and reference materials with the Wan 2.7 model family.
  https://docs.together.ai/docs/wan2.7-quickstart.md
- **Seedance 2.5 quickstart** — Generate multi-shot videos with synchronized audio from text, image, video, and audio inputs.
  https://docs.together.ai/docs/seedance2.5-quickstart.md
- **Build a phone voice agent with Together AI** — Create a real-time phone voice agent from scratch with Twilio Media Streams, Together AI realtime STT, chat completions, realtime TTS, and local voice activity detection.
  https://docs.together.ai/docs/how-to-build-phone-voice-agent.md
- **Build a Lovable clone with Kimi K3** — Build a full-stack Next.js app that generates React apps from a single prompt.
  https://docs.together.ai/docs/how-to-build-a-lovable-clone-with-kimi-k2.md
- **Build a resume-to-website app with structured outputs** — Build an AI-powered site builder that turns PDF resumes into personal websites with structured outputs.
  https://docs.together.ai/docs/pdf-to-website-with-structured-outputs.md
- **Build a real-time image generator with Flux** — Create a real-time text-to-image app with Juggernaut Lightning Flux, Next.js, and Together AI.
  https://docs.together.ai/docs/how-to-build-a-real-time-image-generator.md
- **Build an open source NotebookLM** — Build an open source NotebookLM that turns a PDF into a podcast.
  https://docs.together.ai/docs/open-notebooklm-pdf-to-podcast.md
- **Build an interactive AI tutor** — Create LlamaTutor from scratch, an open source AI tutor with 90k users.
  https://docs.together.ai/docs/ai-tutor.md
- **Build an audio transcription app with Whisper** — Build a real-time AI audio transcription app with Whisper, Next.js, and Together AI.
  https://docs.together.ai/docs/how-to-build-real-time-audio-transcription-app.md
- **Build a chat API on Render** — Deploy an authenticated single-turn chat API backed by Together AI to a Render web service.
  https://docs.together.ai/docs/render-chat-api.md
- **Build an AI search engine** — Build an open source AI search engine inspired by Perplexity with Next.js and Together AI.
  https://docs.together.ai/docs/ai-search-engine.md
- **Build a coding agent** — Build a simple code editing agent from scratch in 400 lines of code.
  https://docs.together.ai/docs/how-to-build-coding-agents.md
- **Agent workflows** — Orchestrate multiple language model calls to solve complex tasks.
  https://docs.together.ai/docs/workflows.md
- **Sequential workflow** — Coordinate a chain of LLM calls to solve a complex task.
  https://docs.together.ai/docs/sequential-agent-workflow.md
- **Parallel workflow** — Execute multiple LLM calls in parallel and aggregate afterwards.
  https://docs.together.ai/docs/parallel-workflows.md
- **Conditional workflow** — Adapt to different tasks by conditionally navigating to various LLMs and tools.
  https://docs.together.ai/docs/conditional-workflows.md
- **Iterative workflow** — Iteratively call LLMs to optimize task performance.
  https://docs.together.ai/docs/iterative-workflow.md
- **Together mixture of agents (MoA)** — Combine responses from multiple open-source LLMs to produce higher-quality outputs with mixture of agents (MoA).
  https://docs.together.ai/docs/mixture-of-agents.md
- **Agent integrations** — Use OSS agent frameworks with Together AI.
  https://docs.together.ai/docs/agent-integrations.md
- **CrewAI** — Use CrewAI with Together AI models to orchestrate AI agent systems.
  https://docs.together.ai/docs/crewai.md
- **LangGraph** — Use LangGraph with Together AI to build agent workflows.
  https://docs.together.ai/docs/langgraph.md
- **DSPy** — Use DSPy to program language models with Together AI.
  https://docs.together.ai/docs/dspy.md
- **PydanticAI** — Use PydanticAI with Together AI.
  https://docs.together.ai/docs/pydanticai.md
- **Agno** — Use Agno with Together AI to build multimodal agents.
  https://docs.together.ai/docs/agno.md
- **AutoGen (AG2)** — Use AutoGen (AG2) to build and orchestrate AI agents with Together AI models.
  https://docs.together.ai/docs/autogen.md
- **Composio** — Use Composio with Together AI.
  https://docs.together.ai/docs/composio.md
- **Power Claude Code with LiteLLM and Together AI** — Run Claude Code on Together coding models through a local LiteLLM proxy.
  https://docs.together.ai/docs/using-together-with-litellm.md
- **Configure Kimi Code with Together AI models** — Power Moonshot AI's coding agent with Together AI-hosted models.
  https://docs.together.ai/docs/how-to-use-kimi-code.md
- **Configure Cline with Together AI models** — Power Cline, an AI coding agent, with Together AI models.
  https://docs.together.ai/docs/how-to-use-cline.md
- **Configure OpenCode with Together AI models** — Power OpenCode, a terminal-based AI coding agent, with Together AI models.
  https://docs.together.ai/docs/how-to-use-opencode.md
- **Configure Qwen Code with Together AI models** — Power Qwen Code with Together AI models.
  https://docs.together.ai/docs/how-to-use-qwen-code.md
- **Configure OpenClaw with Together AI models** — Power OpenClaw, an autonomous agent, with Together AI models.
  https://docs.together.ai/docs/how-to-use-openclaw.md
- **Hugging Face inference quickstart** — Call Together models from Hugging Face Inference clients.
  https://docs.together.ai/docs/quickstart-using-hugging-face-inference.md
- **Vercel AI SDK quickstart** — Call Together models from TypeScript, React, or Next.js with the Vercel AI SDK.
  https://docs.together.ai/docs/using-together-with-vercels-ai-sdk.md
- **Mastra quickstart** — Install Mastra, point an agent at Together AI, and generate a response from a serverless model.
  https://docs.together.ai/docs/using-together-with-mastra.md
- **Next.js quickstart** — Build an app that can ask a single question or chat with an LLM using Next.js and Together AI.
  https://docs.together.ai/docs/nextjs-chat-quickstart.md
- **SDK v3 migration** — Update code and scripts that use Together Python SDK 2.x, TypeScript SDK 0.58, or CLI 2.x for the breaking changes in Python SDK 3.0, TypeScript SDK 1.0, and CLI 3.0.
  https://docs.together.ai/docs/sdk-v3-migration-guide.md
- **Error codes** — Look up API error status codes, their causes, and quick fixes.
  https://docs.together.ai/docs/error-codes.md
- **Deprecations** — Together AI's model lifecycle policy, including upgrades, redirects, and deprecation schedules.
  https://docs.together.ai/docs/deprecations.md

## examples  (1)

- **Together cookbooks & example apps** — Open source notebooks, training recipes, and example apps built on Together AI.
  https://docs.together.ai/examples.md

## intro  (1)

- **Overview** — Run, train, and serve open-weight models on Together AI.
  https://docs.together.ai/intro.md

## learn  (12)

- **Introduction** — Explore the fundamental concepts of the Together AI platform: tokens, context windows, when to use serverless vs. dedicated inference, and how the stack works in practice.
  https://docs.together.ai/learn/index.md
- **How LLMs work** — How a large language model produces text from a prompt, one token at a time.
  https://docs.together.ai/learn/how-llms-work.md
- **Tokens & tokenization** — How tokenization works, what the model reads, and why tokens drive cost and context usage.
  https://docs.together.ai/learn/tokens-and-tokenization.md
- **Context windows** — The model's working memory. A hard limit on the way in, a soft constraint inside it.
  https://docs.together.ai/learn/context-windows.md
- **Inference parameters & sampling** — Temperature, top-k, top-p, and the other settings that shape how a model picks each next token.
  https://docs.together.ai/learn/inference-parameters-and-sampling.md
- **Context engineering** — How to structure context for chat, RAG, and coding agents.
  https://docs.together.ai/learn/prompt-engineering.md
- **Inference metrics: TTFT & TPS** — Two numbers that describe how fast an LLM feels.
  https://docs.together.ai/learn/ttft-and-tps.md
- **Function calling & tool use** — The model plans, your code runs the tool. How structured tool calls and agent loops actually work.
  https://docs.together.ai/learn/function-calling-and-tool-use.md
- **Structured outputs & JSON mode** — Force the model to produce schema-valid output.
  https://docs.together.ai/learn/structured-outputs.md
- **When to fine-tune vs. prompt** — Prompting steers an existing model. Fine-tuning changes its weights. You should almost always try prompting first.
  https://docs.together.ai/learn/finetune-vs-prompt.md
- **Choosing a deployment option** — Deploy your model with serverless, dedicated endpoints, or dedicated containers.
  https://docs.together.ai/learn/choosing-a-deployment-option.md
- **Quantization** — What quantization is, how lower precision speeds up inference, and the quality tradeoff.
  https://docs.together.ai/learn/quantization.md

## reference  (196)

- **Sprocket SDK reference** — API reference for Sprocket classes, functions, and configuration.
  https://docs.together.ai/reference/dci-reference-sprocket.md
- **Create chat completion** — Generate a model response for a given chat conversation. Supports single queries and multi-turn conversations with system, user, and assistant messages.
  https://docs.together.ai/reference/chat-completions.md
- **Create response** — Create a model response using the OpenAI Responses API format, supporting streaming, function calling, custom tools, client-side `tool_search`, structured outputs, and reasoning.
  https://docs.together.ai/reference/responses.md
- **Create image** — Use an image model to generate an image for a given prompt.
  https://docs.together.ai/reference/post-images-generations.md
- **Create audio generation request** — Generate audio from input text
  https://docs.together.ai/reference/audio-speech.md
- **Create realtime text-to-speech** — Establishes a WebSocket connection for real-time text-to-speech generation. This endpoint uses WebSocket protocol (wss://api.together.ai/v1/audio/speech/websocket) for bidirectional streaming communication.
  https://docs.together.ai/reference/audio-speech-websocket.md
- **List voices** — Fetch available voices for each model
  https://docs.together.ai/reference/voices-list.md
- **Create audio transcription request** — Transcribes audio into text
  https://docs.together.ai/reference/audio-transcriptions.md
- **Create audio translation request** — Translates audio into English
  https://docs.together.ai/reference/audio-translations.md
- **Real-time audio transcription via WebSocket** — Establishes a WebSocket connection for real-time audio transcription. This endpoint uses WebSocket protocol (wss://api.together.ai/v1/realtime) for bidirectional streaming communication.
  https://docs.together.ai/reference/audio-transcriptions-realtime.md
- **Create video** — Create a video
  https://docs.together.ai/reference/create-videos.md
- **Fetch video metadata** — Fetch video metadata
  https://docs.together.ai/reference/get-videos-id.md
- **Create a rerank request** — Rerank a list of documents by relevance to a query. Returns a relevance score and ordering index for each document.
  https://docs.together.ai/reference/rerank.md
- **Create completion** — Generate text completions for a given prompt using a language, code, or image model.
  https://docs.together.ai/reference/completions.md
- **List batch jobs** — List all batch jobs for the authenticated user
  https://docs.together.ai/reference/batch-list.md
- **Create a batch job** — Create a new batch job with the given input file and endpoint
  https://docs.together.ai/reference/batch-create.md
- **Get a batch job** — Get details of a batch job by ID
  https://docs.together.ai/reference/batch-get.md
- **Cancel a batch job** — Cancel a batch job by ID
  https://docs.together.ai/reference/batch-cancel.md
- **List supported models** — Returns the models supported by the RL service and their limits for training/sampling operations.
  https://docs.together.ai/reference/post-training/supported-models-list.md
- **Estimate rollout time and price** — Estimates rollout-only time, generator GPU-hours, billed GPU-hours of the whole model resource, and price for a supported model and GPU type. Each generator replica may contain several inference servers or span multiple nodes. Assumes identical episodes, exact reuse of generated tokens between turns…
  https://docs.together.ai/reference/post-training/rollouts-estimate.md
- **List model resources** — Lists the caller's model resources.
  https://docs.together.ai/reference/post-training/model-resources-list.md
- **Create model resources** — Provisions a standalone model resource that training sessions can attach to.
  https://docs.together.ai/reference/post-training/model-resources-create.md
- **Estimate on-demand model resource cost** — Estimates a model resource's on-demand hourly price without creating it.
  https://docs.together.ai/reference/post-training/model-resources-estimate-cost.md
- **Get model resources** — Gets a model resource by its ID and returns its details.
  https://docs.together.ai/reference/post-training/model-resources-get.md
- **Extend model resources expiry** — Keeps a ready model resource from stopping for inactivity for at least the given number of seconds from now. It moves the resource's `expires_at` to at least that time, and never earlier. Every operation on the resource's sessions already keeps it up for `inactive_timeout` seconds, so use this only…
  https://docs.together.ai/reference/post-training/model-resources-extend-expiry.md
- **Stop model resources** — Stops the model resource and releases its allocated compute. If active training sessions are attached, the request fails unless `force=true`. A forced stop also stops all attached training sessions.
  https://docs.together.ai/reference/post-training/model-resources-stop.md
- **List training sessions** — Lists all training sessions.
  https://docs.together.ai/reference/post-training/training-sessions-list.md
- **Create training session** — Creates a training session and returns its details.
  https://docs.together.ai/reference/post-training/training-sessions-create.md
- **Get training session** — Gets a training session by its ID and returns its details.
  https://docs.together.ai/reference/post-training/training-sessions-get.md
- **Update a training session** — Updates the display name or metadata associated with a training session. Omitted fields remain unchanged, and empty strings clear existing values.
  https://docs.together.ai/reference/post-training/training-sessions-update.md
- **Stop training session** — Stops a training session.
  https://docs.together.ai/reference/post-training/training-sessions-stop.md
- **Forward-backward pass** — Submits a forward-backward pass operation that will asynchronously compute gradients via backpropagation.
  https://docs.together.ai/reference/post-training/operations-forward-backward-create.md
- **Get forward-backward operation** — Retrieves the current status and result of a forward-backward operation.
  https://docs.together.ai/reference/post-training/operations-forward-backward-get.md
- **Custom forward-backward pass** — Submits a forward-backward pass driven by externally computed gradients of the loss with respect to per-token log-probabilities.
  https://docs.together.ai/reference/post-training/operations-custom-forward-backward-create.md
- **Get custom forward-backward operation** — Retrieves the current status and result of a custom forward-backward operation.
  https://docs.together.ai/reference/post-training/operations-custom-forward-backward-get.md
- **Optimizer step** — Submits an optimizer step operation that will asynchronously apply accumulated gradients to update model parameters. Does not make the updated parameters available for sampling; call `weights-sync` afterwards when you want subsequent samples to use the updated policy.
  https://docs.together.ai/reference/post-training/operations-optim-step-create.md
- **Get optim-step operation** — Retrieves the current status and result of an optim-step operation.
  https://docs.together.ai/reference/post-training/operations-optim-step-get.md
- **Sample** — Submits a sample operation that will asynchronously generate text completions with logprobs.
  https://docs.together.ai/reference/post-training/operations-sample-create.md
- **Get sample operation** — Retrieves the current status and result of a sample operation.
  https://docs.together.ai/reference/post-training/operations-sample-get.md
- **Weights sync** — Submits a weights-sync operation that makes the session's current trained parameters available for sampling. Call this after `optim-step` when you want subsequent samples to use the updated policy.
  https://docs.together.ai/reference/post-training/operations-weights-sync-create.md
- **Get weights-sync operation** — Retrieves the current status and result of a weights-sync operation.
  https://docs.together.ai/reference/post-training/operations-weights-sync-get.md
- **Create inference checkpoint** — Submits an operation that will asynchronously save the current LoRA adapter as an inference checkpoint and upload it to object storage.
  https://docs.together.ai/reference/post-training/operations-inference-checkpoint-create.md
- **Get inference checkpoint operation** — Retrieves the current status and result of an inference checkpoint operation.
  https://docs.together.ai/reference/post-training/operations-inference-checkpoint-get.md
- **Save training checkpoint** — Submits an operation that will asynchronously save the full training state (adapter + optimizer + step).
  https://docs.together.ai/reference/post-training/operations-training-checkpoint-create.md
- **Get save training checkpoint operation** — Retrieves the current status and result of a save training checkpoint operation.
  https://docs.together.ai/reference/post-training/operations-training-checkpoint-get.md
- **List checkpoints** — Lists training and inference checkpoints owned by the caller, newest first. Filter by type, session, or base model, for example to recover a checkpoint ID for resume.
  https://docs.together.ai/reference/post-training/checkpoints-list.md
- **Get checkpoint** — Returns metadata for a checkpoint: type, base model, LoRA rank, step, and owning session.
  https://docs.together.ai/reference/post-training/checkpoints-get.md
- **Download checkpoint** — Returns presigned URLs for downloading a checkpoint's model files. Only inference checkpoints support downloading.
  https://docs.together.ai/reference/post-training/checkpoints-download.md
- **Prepare a fine-tuned model for FP4 inference** — Prepares a fine-tuned model for FP4 inference: an adapter is merged into its base model and the result quantized to FP4; a full model is quantized as it is. The model is resolved when the request is made, so a request naming a model that does not exist in the project, was not produced by fine-tuning…
  https://docs.together.ai/reference/post-training/fp4-inference-create.md
- **Estimate FP4 preparation cost** — Reports the price and expected wall-clock time for preparing the model named by `model_object_id` or the deprecated `adapter_object_id` without creating a job. The request body is the same as POST /shaping/prepare-for-fp4-inference, so a caller can price exactly the job it is about to submit.
  https://docs.together.ai/reference/post-training/fp4-inference-estimate.md
- **List FP4 preparation jobs** — List shaping jobs owned by the caller's project.
  https://docs.together.ai/reference/post-training/shaping-jobs-list.md
- **Get FP4 preparation job** — Retrieve a shaping job owned by the caller's project.
  https://docs.together.ai/reference/post-training/shaping-jobs-get.md
- **Cancel FP4 preparation job** — Request cancellation of a shaping job owned by the caller's project.
  https://docs.together.ai/reference/post-training/shaping-jobs-cancel.md
- **List FP4 preparation job events** — List events for a shaping job owned by the caller's project.
  https://docs.together.ai/reference/post-training/shaping-jobs-list-events.md
- **Create job** — Create a fine-tuning job with the provided model and training data.
  https://docs.together.ai/reference/post-fine-tunes.md
- **Estimate price** — Estimate the price of a fine-tuning job.
  https://docs.together.ai/reference/post-fine-tunes-estimate-price.md
- **Preview tokenized data** — Preview how sampled rows from a fine-tuning training file will be tokenized before packing.
  https://docs.together.ai/reference/post-fine-tunes-preview.md
- **List all jobs** — List the metadata for all fine-tuning jobs. Returns a list of FinetuneResponseTruncated objects.
  https://docs.together.ai/reference/get-fine-tunes.md
- **List job** — List the metadata for a single fine-tuning job.
  https://docs.together.ai/reference/get-fine-tunes-id.md
- **List job events** — List the events for a single fine-tuning job.
  https://docs.together.ai/reference/get-fine-tunes-id-events.md
- **List checkpoints** — List the checkpoints for a single fine-tuning job.
  https://docs.together.ai/reference/get-fine-tunes-id-checkpoint.md
- **Get metrics** — Retrieves recorded training metrics for a fine-tuning job in chronological order. All query parameters are optional: omit them to retrieve all metrics.
  https://docs.together.ai/reference/get-fine-tunes-id-metrics.md
- **Download tokenized dataset** — Get a presigned URL for the tokenized dataset archive generated for a fine-tune job.
  https://docs.together.ai/reference/get-fine-tunes-id-download-tokenized-dataset.md
- **Download model** — Receive a compressed fine-tuned model or checkpoint.
  https://docs.together.ai/reference/get-finetune-download.md
- **Cancel job** — Cancel a currently running fine-tuning job. Returns a FinetuneResponseTruncated object.
  https://docs.together.ai/reference/post-fine-tunes-id-cancel.md
- **Delete a fine-tune job** — Delete a fine-tuning job.
  https://docs.together.ai/reference/delete-fine-tunes-id.md
- **List supported models** — List models supported for fine-tuning.
  https://docs.together.ai/reference/get-fine-tunes-models-supported.md
- **Get model limits** — Get model limits for a specific fine-tuning model.
  https://docs.together.ai/reference/get-fine-tunes-models-limits.md
- **List all files** — List the metadata for all uploaded data files.
  https://docs.together.ai/reference/get-files.md
- **Retrieve file metadata** — Retrieve the metadata for a single uploaded data file.
  https://docs.together.ai/reference/get-files-id.md
- **Delete a file** — Delete a previously uploaded data file.
  https://docs.together.ai/reference/delete-files-id.md
- **Get file contents** — Get the contents of a single uploaded data file.
  https://docs.together.ai/reference/get-files-id-content.md
- **Upload a file** — Upload a file with specified purpose, file name, and file type.
  https://docs.together.ai/reference/upload-file.md
- **Create a GPU cluster** — Create an Instant Cluster on Together's high-performance GPU clusters. With features like on-demand scaling, long-lived resizable high-bandwidth shared DC-local storage, Kubernetes and Slurm cluster flavors, a REST API, and Terraform support, you can run workloads flexibly without complex infrastruc…
  https://docs.together.ai/reference/clusters-create.md
- **List all GPU clusters** — List all GPU clusters.
  https://docs.together.ai/reference/clusters-list.md
- **Get GPU cluster by cluster ID** — Retrieve information about a specific GPU cluster.
  https://docs.together.ai/reference/clusters-get.md
- **Update a GPU cluster** — Update the configuration of an existing GPU cluster.
  https://docs.together.ai/reference/clusters-update.md
- **Delete GPU cluster by cluster ID** — Delete a GPU cluster by cluster ID.
  https://docs.together.ai/reference/clusters-delete.md
- **Create a shared volume** — Instant Clusters supports long-lived, resizable in-DC shared storage with user data persistence. You can dynamically create and attach volumes to your cluster at cluster creation time, and resize as your data grows. All shared storage is backed by multi-NIC bare metal paths, ensuring high-throughput…
  https://docs.together.ai/reference/clusters_storages-create.md
- **List all shared volumes** — List all shared volumes.
  https://docs.together.ai/reference/clusters_storages-list.md
- **Get a shared volume by ID** — Retrieve information about a specific shared volume.
  https://docs.together.ai/reference/clusters_storages-get.md
- **Update a shared volume** — Update the configuration of an existing shared volume.
  https://docs.together.ai/reference/clusters_storages-update.md
- **Delete a shared volume by ID** — Delete a shared volume. Note that if this volume is attached to a cluster, deleting will fail.
  https://docs.together.ai/reference/clusters_storages-delete.md
- **Remediation get** — Retrieve the status of a specific remdiation on a specific instance in a specific cluster.
  https://docs.together.ai/reference/remediation-get.md
- **List remediations** — Lists remediations for an instance or cluster.
  https://docs.together.ai/reference/remediation-list.md
- **Remediation create** — Creates a new remediation for an instance.
  https://docs.together.ai/reference/remediation-create.md
- **Remediation approve** — Approves a pending remediation.
  https://docs.together.ai/reference/remediation-approve.md
- **Remediation cancel** — Cancels a pending remediation.
  https://docs.together.ai/reference/remediation-cancel.md
- **Remediation reject** — Rejects a pending remediation.
  https://docs.together.ai/reference/remediation-reject.md
- **Get the list of deployments** — Get a list of all deployments in your project
  https://docs.together.ai/reference/deployments-list.md
- **Create a new deployment** — Create a new deployment with specified configuration
  https://docs.together.ai/reference/deployments-create.md
- **Get a deployment by ID or name** — Retrieve details of a specific deployment by its ID or name
  https://docs.together.ai/reference/deployments-get.md
- **Update a deployment** — Update an existing deployment configuration
  https://docs.together.ai/reference/deployments-update.md
- **Delete a deployment** — Delete an existing deployment
  https://docs.together.ai/reference/deployments-delete.md
- **Get logs for a deployment** — Retrieve logs from a deployment, optionally filtered by replica ID.
  https://docs.together.ai/reference/deployments-logs.md
- **List revision history events of a deployment** — Returns the revision history of the deployment, in descending order. Defaults to the most recent events. Only the 200 most recent events are retained per deployment; paginating past that returns an empty list.
  https://docs.together.ai/reference/deployments-revisions-list.md
- **Get the full configuration of a specific revision** — Returns the deployment configuration defined by the specified revision. Only the 50 most recent revisions per deployment retain their configuration; older revisions return 404 even while they still appear in the revision history. The deployment's currently active revision is always available, regard…
  https://docs.together.ai/reference/deployments-revisions-get.md
- **Roll back a deployment to a previous revision** — Re-applies the spec of a previous revision. Pods running the target revision will be retained. Other pods will be drained and restarted with the target revision. Only the 50 most recent revisions per deployment can be rolled back to; older targets return 404.
  https://docs.together.ai/reference/deployments-rollback.md
- **Get the list of project secrets** — Retrieve all secrets in your project
  https://docs.together.ai/reference/deployments-secrets-list.md
- **Create a new secret** — Create a new secret to store sensitive configuration values
  https://docs.together.ai/reference/deployments-secrets-create.md
- **Get a secret by ID or name** — Retrieve details of a specific secret by its ID or name
  https://docs.together.ai/reference/deployments-secrets-get.md
- **Update a secret** — Update an existing secret's value or metadata
  https://docs.together.ai/reference/deployments-secrets-update.md
- **Delete a secret** — Delete an existing secret
  https://docs.together.ai/reference/deployments-secrets-delete.md
- **Download a file** — Download a file by redirecting to a signed URL
  https://docs.together.ai/reference/deployments-storage-get.md
- **Get a file download URL** — Create a signed URL for downloading a deployment storage file
  https://docs.together.ai/reference/deployments-storage-get-url.md
- **Get the list of project volumes** — Retrieve all volumes in your project
  https://docs.together.ai/reference/deployments-storage-volumes-list.md
- **Create a new volume** — Create a new volume to preload files in deployments
  https://docs.together.ai/reference/deployments-storage-volumes-create.md
- **Get a volume by ID or name** — Retrieve details of a specific volume by its ID or name
  https://docs.together.ai/reference/deployments-storage-volumes-get.md
- **Update a volume** — Update an existing volume's configuration or contents
  https://docs.together.ai/reference/deployments-storage-volumes-update.md
- **Delete a volume** — Delete an existing volume
  https://docs.together.ai/reference/deployments-storage-volumes-delete.md
- **Submit a queued job** — Submit a new job to the queue for asynchronous processing. Jobs are processed in strict priority order (higher priority first, FIFO within the same priority). Returns a request ID that can be used to poll status or cancel the job.
  https://docs.together.ai/reference/queue-submit.md
- **Get job status** — Poll the current status of a previously submitted job. Provide the request_id and model as query parameters.
  https://docs.together.ai/reference/queue-status.md
- **Cancel a queued job** — Cancel a pending job. Only jobs in pending status can be canceled. Running jobs cannot be stopped. Returns the job status after the attempt. If the job is not pending, returns 409 with the current status unchanged.
  https://docs.together.ai/reference/queue-cancel.md
- **Clear a model's pending jobs** — Cancel all pending jobs for the given model. Running jobs are left untouched. Returns the number of jobs that were canceled.
  https://docs.together.ai/reference/queue-clear.md
- **Get queue metrics** — Get the current queue statistics for a model, including pending and running job counts.
  https://docs.together.ai/reference/queue-metrics.md
- **Identify the caller** — Returns identity information for the authenticated caller. Accepts project API keys and user session JWTs. The response `type` indicates which fields are present. For project-scoped credentials, `project.slug` can be used with an endpoint slug as `<project_slug>/<endpoint_slug>` to form the `model`…
  https://docs.together.ai/reference/whoami.md
- **List projects** — Retrieve a list of accessible projects.
  https://docs.together.ai/reference/projects-list.md
- **Get billing usage** — Returns billing usage for the project associated with the authentication token. Finalized usage is grouped into line items through the end of yesterday at daily granularity or the last completed hour at hourly granularity (UTC).
  https://docs.together.ai/reference/billing-usage.md
- **List endpoints** — Lists the dedicated inference endpoints owned by the specified project.
  https://docs.together.ai/reference/dmi/endpoints-list.md
- **Create an endpoint** — Creates a stable, inference-addressable endpoint. Add one or more deployments and configure its traffic split before sending inference requests to the endpoint name.
  https://docs.together.ai/reference/dmi/endpoints-create.md
- **Get an endpoint** — Retrieves an endpoint and lightweight summaries of the deployments attached to it.
  https://docs.together.ai/reference/dmi/endpoints-get.md
- **Update an endpoint** — Updates mutable endpoint fields such as its endpoint string, visibility, or deployment traffic split. Use `updateMask` to select fields explicitly and `etag` in the request body for optimistic concurrency.
  https://docs.together.ai/reference/dmi/endpoints-update.md
- **Delete an endpoint** — Permanently deletes an endpoint. Delete its deployments first; use `etag` to reject the request if the endpoint changed after it was read.
  https://docs.together.ai/reference/dmi/endpoints-delete.md
- **List endpoint events** — Lists an endpoint's audit and lifecycle events newest first. The feed combines endpoint changes with provisioning, scaling, readiness, rollout, and other events from deployments under the endpoint.
  https://docs.together.ai/reference/dmi/endpoints-list-events.md
- **Get endpoint analytics** — Returns aggregated request, token, latency, throughput, error, and resource-utilization metrics for an endpoint over a time range. Optionally includes time-series buckets and a per-deployment breakdown.
  https://docs.together.ai/reference/dmi/endpoints-analytics.md
- **List organization endpoints** — Lists endpoints shared with every project in the specified organization. Project-private and public endpoints are not included.
  https://docs.together.ai/reference/dmi/endpoints-list-organization.md
- **List deployments** — Lists the deployments attached to an endpoint, including their model, configuration, scaling settings, placement, and current status.
  https://docs.together.ai/reference/dmi/deployments-list.md
- **Create a deployment** — Creates a model deployment under an endpoint. The deployment provisions asynchronously; monitor its status before routing live traffic to it.
  https://docs.together.ai/reference/dmi/deployments-create.md
- **Get a deployment** — Retrieves a deployment's desired configuration, placement, runtime information, and current provisioning status.
  https://docs.together.ai/reference/dmi/deployments-get.md
- **Update a deployment** — Updates mutable deployment fields such as its model, configuration, autoscaling bounds, or LoRA support. Changes that affect serving may trigger asynchronous reprovisioning.
  https://docs.together.ai/reference/dmi/deployments-update.md
- **Delete a deployment** — Permanently deletes a deployment from its endpoint. Remove the deployment from live traffic first; use `etag` to reject the request if it changed after it was read.
  https://docs.together.ai/reference/dmi/deployments-delete.md
- **List deployment adapters** — Lists LoRA adapters attached to a deployment with per-cluster load state.
  https://docs.together.ai/reference/dmi/adapters-list.md
- **Add a deployment adapter** — Attaches a LoRA adapter to a deployment. If the deployment is at adapter capacity, force can evict the oldest adapter.
  https://docs.together.ai/reference/dmi/adapters-add.md
- **Get a deployment adapter** — Gets an adapter attachment by its `dad_` id and returns its per-cluster load state.
  https://docs.together.ai/reference/dmi/adapters-get.md
- **Update a deployment adapter** — Updates the pinned revision of an adapter attachment by its `dad_` id using its row-level etag for optimistic concurrency.
  https://docs.together.ai/reference/dmi/adapters-update.md
- **Remove a deployment adapter** — Detaches an adapter attachment by its `dad_` id using its row-level etag for optimistic concurrency.
  https://docs.together.ai/reference/dmi/adapters-remove.md
- **List placement profiles** — Lists reusable, project-visible placement policies that control the regions where deployments may be scheduled.
  https://docs.together.ai/reference/dmi/placement-profiles-list.md
- **Get a placement profile** — Retrieves a reusable placement profile and its ordered region preferences.
  https://docs.together.ai/reference/dmi/placement-profiles-get.md
- **List inference instance types** — Lists hardware instance types currently available to inference deployments, including GPU resources, pricing, regions, and best-effort capacity headroom.
  https://docs.together.ai/reference/dmi/instance-types-list.md
- **Get an inference instance type** — Retrieves the GPU resources, pricing, regional availability, and best-effort capacity headroom for one inference instance type.
  https://docs.together.ai/reference/dmi/instance-types-get.md
- **List A/B experiments** — Lists the managed live-traffic experiments configured for an endpoint.
  https://docs.together.ai/reference/dmi/ab-experiments-list.md
- **Create an A/B experiment** — Creates a managed control/variant split across two to 20 deployments under the same endpoint. Exactly one member is the control, member percentages must add up to 100, and the split applies only to traffic that the endpoint would otherwise send to the control.
  https://docs.together.ai/reference/dmi/ab-experiments-create.md
- **Get an A/B experiment** — Retrieves an A/B experiment and its participating deployments, roles, and traffic percentages.
  https://docs.together.ai/reference/dmi/ab-experiments-get.md
- **Update an A/B experiment** — Updates an experiment's description or member traffic percentages. Use the experiment etag for optimistic concurrency.
  https://docs.together.ai/reference/dmi/ab-experiments-update.md
- **Delete an A/B experiment** — Deletes an A/B experiment and removes its managed traffic split. The deployments themselves are not deleted.
  https://docs.together.ai/reference/dmi/ab-experiments-delete.md
- **List shadow experiments** — Lists experiments that mirror sampled endpoint traffic to target deployments without affecting client responses. Set `includeTargets=true` to include target details inline.
  https://docs.together.ai/reference/dmi/shadow-experiments-list.md
- **Create a shadow experiment** — Creates an experiment that mirrors a sampled portion of endpoint traffic to one or more target deployments without returning their responses to clients. Add a description with the update operation after creation.
  https://docs.together.ai/reference/dmi/shadow-experiments-create.md
- **Get a shadow experiment** — Retrieves a shadow experiment, including its sampling strategy and target deployments.
  https://docs.together.ai/reference/dmi/shadow-experiments-get.md
- **Update a shadow experiment** — Updates a shadow experiment's description or source sampling strategy. `updateMask` is required; source changes also require the current `etag` in the request body.
  https://docs.together.ai/reference/dmi/shadow-experiments-update.md
- **Delete a shadow experiment** — Deletes a shadow experiment and its target records. The underlying deployments are not deleted.
  https://docs.together.ai/reference/dmi/shadow-experiments-delete.md
- **List shadow experiment targets** — Lists the deployments that receive mirrored requests from a shadow experiment.
  https://docs.together.ai/reference/dmi/shadow-experiment-targets-list.md
- **Create a shadow experiment target** — Adds a deployment under the same endpoint as a target for mirrored requests.
  https://docs.together.ai/reference/dmi/shadow-experiment-targets-create.md
- **Get a shadow experiment target** — Retrieves one target configured to receive mirrored requests from a shadow experiment.
  https://docs.together.ai/reference/dmi/shadow-experiment-targets-get.md
- **Update a shadow experiment target** — Updates a shadow target's name, deployment, or description. `updateMask` is required and must select at least one mutable field.
  https://docs.together.ai/reference/dmi/shadow-experiment-targets-update.md
- **Delete a shadow experiment target** — Removes a target from a shadow experiment without deleting the underlying deployment.
  https://docs.together.ai/reference/dmi/shadow-experiment-targets-delete.md
- **List endpoint rollouts** — Lists rollout histories for an endpoint. Use `filter=ROLLOUT_FILTER_ACTIVE` to return only the active rollout, if one exists.
  https://docs.together.ai/reference/dmi/rollouts-list.md
- **Preview rollout defaults** — Returns the values a create request would pick for any field left unset, plus the capacity context needed to display them, without creating a rollout. Responses are display state only and re-validated authoritatively at create and start; do not copy response values back into a create request.
  https://docs.together.ai/reference/dmi/rollouts-preview-defaults.md
- **Create a rollout** — Creates a rollout in the pending state without shifting traffic. Start the rollout in a separate request after reviewing its strategy and metric gates.
  https://docs.together.ai/reference/dmi/rollouts-create.md
- **Get a rollout** — Retrieves a rollout's strategy, lifecycle state, current traffic percentage, step history, and metric-gate results.
  https://docs.together.ai/reference/dmi/rollouts-get.md
- **Delete a rollout** — Deletes a rollout record. An active rollout must be aborted or completed before it can be deleted.
  https://docs.together.ai/reference/dmi/rollouts-delete.md
- **Start a rollout** — Starts a pending rollout and begins its configured traffic-shifting workflow.
  https://docs.together.ai/reference/dmi/rollouts-start.md
- **Pause a rollout** — Requests a running or stabilizing rollout to pause and records an optional reason. The response returns the PAUSING snapshot; poll GetRollout until state is PAUSED to confirm the executor has parked.
  https://docs.together.ai/reference/dmi/rollouts-pause.md
- **Resume a rollout** — Resumes a pausing, paused, or system-paused rollout from its current step and traffic split.
  https://docs.together.ai/reference/dmi/rollouts-resume.md
- **Promote a rollout** — Completes a running or paused rollout immediately by sending all live traffic to the target deployment.
  https://docs.together.ai/reference/dmi/rollouts-promote.md
- **Cancel a rollout** — Cancels a running, pausing, paused, system-paused, or stabilizing rollout by freezing the current traffic split into standing weights. Revert is removed and rejected; after canceling, start another canary rollout in either direction or rebalance the traffic split. The response is the accepted rollou…
  https://docs.together.ai/reference/dmi/rollouts-cancel.md
- **List supported models** — Lists Together-hosted base models that can be deployed for dedicated inference, together with their capabilities and certified deployment profiles.
  https://docs.together.ai/reference/dmi/supported-models-list.md
- **Get a supported model** — Retrieves a Together-hosted base model and the certified model, configuration, hardware, and performance profiles available for deployment.
  https://docs.together.ai/reference/dmi/supported-models-get.md
- **List project models** — Lists custom model resources owned by the specified project. Use the organization endpoint to list models shared across projects or the supported-model catalog to discover Together-hosted base models.
  https://docs.together.ai/reference/dmi/models-list.md
- **Create a model** — Registers a custom model resource in the project. Registration creates the model's metadata; upload or import model files separately before deploying it.
  https://docs.together.ai/reference/dmi/models-create.md
- **Get a model** — Retrieves a custom model's metadata, visibility, weight information, and base-model relationship.
  https://docs.together.ai/reference/dmi/models-get.md
- **Update a model** — Updates mutable model metadata such as its inference name, description, base model, or visibility.
  https://docs.together.ai/reference/dmi/models-update.md
- **Delete a model** — Permanently deletes a custom model resource. The model must not be in use by an active deployment.
  https://docs.together.ai/reference/dmi/models-delete.md
- **List model files** — Lists files in the latest or specified revision of a model, including paths, sizes, and content hashes.
  https://docs.together.ai/reference/dmi/models-list-files.md
- **List model revisions** — Lists the immutable file revisions available for a custom model, newest first.
  https://docs.together.ai/reference/dmi/models-list-revisions.md
- **Get a model revision** — Retrieves metadata for one immutable revision of a custom model's files.
  https://docs.together.ai/reference/dmi/models-get-revision.md
- **List organization models** — Lists custom models shared with every project in the specified organization. Project-private and public models are not included.
  https://docs.together.ai/reference/dmi/models-list-organization.md
- **Get organization model** — Retrieves a custom model shared with every project in the specified organization, regardless of which project owns it. Returns not found if the model belongs to another organization or is not organization-scoped.
  https://docs.together.ai/reference/dmi/models-get-organization.md
- **Create a remote model upload** — Starts an asynchronous job that imports model files from Hugging Face or a presigned URL into a registered model and creates a model revision when the import completes.
  https://docs.together.ai/reference/dmi/model-uploads-create.md
- **List remote model uploads** — Lists asynchronous jobs that import model files from Hugging Face or a presigned remote URL.
  https://docs.together.ai/reference/dmi/model-uploads-list.md
- **Get a remote model upload** — Retrieves the status, progress details, retry counts, and timestamps for a remote model import job.
  https://docs.together.ai/reference/dmi/model-uploads-get.md
- **List remote model upload events** — Lists progress and diagnostic events for a remote model import job.
  https://docs.together.ai/reference/dmi/model-uploads-list-events.md
- **List model configurations** — Lists production-ready configuration revisions compatible with a reference model. Specify the model with `referenceModel` or the deprecated `referenceModelId`; if both are supplied, they must identify the same model. Results include public configurations and configurations owned by the specified pro…
  https://docs.together.ai/reference/dmi/configs-list.md
- **Get a model configuration** — Retrieves a model configuration revision by ID, including its runtime selectors and certifications.
  https://docs.together.ai/reference/dmi/configs-get.md
- **Get started** — Install the Together CLI to deploy endpoints, fine-tune models, and manage GPU clusters from your terminal.
  https://docs.together.ai/reference/cli/getting-started.md
- **Telemetry** — Understand what the Together CLI tracks, how to opt out, and where the local config file lives.
  https://docs.together.ai/reference/cli/telemetry.md
- **Models** — Register, upload, and inspect models and adapters for dedicated model inference from your terminal.
  https://docs.together.ai/reference/cli/models.md
- **Endpoints** — Deploy models and manage endpoints, deployments, and traffic for dedicated model inference from your terminal.
  https://docs.together.ai/reference/cli/endpoints.md
- **Files** — Upload and manage datasets for use in fine-tuning, calibration, and batch inference.
  https://docs.together.ai/reference/cli/files.md
- **Fine-tuning** — Create, monitor, and manage fine-tuning jobs from your terminal.
  https://docs.together.ai/reference/cli/finetune.md
- **Training** — Inspect post-training resources, sessions, and checkpoints, and prepare trained LoRA adapters for FP4 inference from your terminal.
  https://docs.together.ai/reference/cli/training.md
- **Batches** — Submit, monitor, download, and cancel batch inference jobs from your terminal.
  https://docs.together.ai/reference/cli/batches.md
- **Clusters** — Reserve, configure, and manage GPU clusters from your terminal.
  https://docs.together.ai/reference/cli/clusters.md
- **Login** — Log in to the Together CLI with your browser.
  https://docs.together.ai/reference/cli/auth.md
- **Projects** — List the Together AI projects the CLI's credentials can access.
  https://docs.together.ai/reference/cli/projects.md
- **Whoami** — Show the project and organization for the credentials the Together CLI uses.
  https://docs.together.ai/reference/cli/whoami.md
- **Jig CLI reference** — Reference for Jig CLI commands, pyproject.toml configuration, and environment variables for dedicated container inference.
  https://docs.together.ai/reference/cli/jig.md

