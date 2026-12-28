"use strict";

const $ = (id) => document.getElementById(id);

// Builds DOM nodes from text only, so data is never parsed as HTML.
function el(tag, attrs, ...children) {
  const node = document.createElement(tag);
  Object.assign(node, attrs);
  node.append(...children);
  return node;
}

async function get(url) {
  const response = await fetch(url);
  if (!response.ok) throw new Error(`${url}: ${response.status}`);
  return response.json();
}

const card = (title, detail, kind = "") =>
  el("div", { className: `card ${kind}` }, el("strong", {}, title), el("span", {}, detail));

function drawDiagram(config, resources) {
  const nat = resources.some((r) => r.type === "aws_nat_gateway");
  const zones = Object.entries(config.subnets).map(([az, subnet]) =>
    el("div", { className: "zone" },
      el("h4", {}, az),
      card("Public subnet", subnet.public_cidr + (nat ? " · NAT gateway" : ""), "public"),
      card("Private subnet", subnet.private_cidr, "private")));

  $("diagram").replaceChildren(
    card("Allowed clients → edge security group", `443 from ${config.ingress_cidrs.join(", ")} (no load balancer created)`, "edge"),
    el("div", { className: "arrow" }, `↓ TCP ${config.app_port}`),
    el("div", { className: "vpc" },
      el("h3", {}, `VPC ${config.vpc_cidr}`),
      el("div", { className: "zones" }, ...zones),
      el("div", { className: "grid" },
        card("App security group", nat ? "egress 443: S3 and internet" : "egress 443: S3 only"),
        card("EC2 launch template", `${config.instance_type} · ${config.root_volume_gib} GiB encrypted · IMDSv2 · no instance`),
        card("Internet gateway", nat ? "public routes + NAT egress" : "public routes only"),
        card("S3 gateway endpoint", "private route tables"))),
    el("div", { className: "arrow" }, "↓ prefix-scoped access"),
    el("div", { className: "grid" },
      card("IAM role", `${config.object_prefix}/* only`, "iam"),
      card("S3 bucket", config.bucket_name, "data"),
      card("KMS key", `rotation on · ${config.kms_deletion_window_days}-day deletion window`, "data")));
}

async function showProfile() {
  const data = await get(`/api/profiles/${$("profile").value}`);
  drawDiagram(data.config, data.resources);
  $("summary").textContent = `${data.resources.length} resources would be created · plan from terraform test with a mocked AWS provider`;
  $("resources").replaceChildren(...data.resources.map((r) => el("li", {}, el("code", {}, r.address))));
}

const show = (value) => (typeof value === "object" ? JSON.stringify(value, null, 1) : String(value));

function table(id, head, rows) {
  $(id).replaceChildren(
    el("thead", {}, el("tr", {}, ...head.map((h) => el("th", {}, h)))),
    el("tbody", {}, ...rows));
}

async function showDiff() {
  const rows = (await get("/api/diff")).filter((row) => row.changed || !$("only-changed").checked);
  table("diff", ["variable", "dev", "prod"], rows.map((row) =>
    el("tr", { className: row.changed ? "changed" : "" },
      el("th", {}, row.key), el("td", {}, show(row.dev)), el("td", {}, show(row.prod)))));
}

async function showEvidence() {
  const data = await get("/api/evidence");
  $("provenance").textContent = `Recorded ${data.generated_at} with Terraform ${data.versions.terraform}. Static record: this page does not run tests.`;
  $("tests").replaceChildren(...data.terraform_tests.map((t) =>
    el("li", {}, el("b", { className: t.status }, t.status), ` ${t.run} `, el("small", {}, t.file))));
  if (!data.ansible_runs.length) {
    $("ansible").replaceChildren(el("caption", {}, "Not recorded in this run."));
    return;
  }
  table("ansible", ["play", "ok", "changed", "failed"], data.ansible_runs.map((run) =>
    el("tr", {}, ...[run.step, run.ok, run.changed, run.failed].map((v) => el("td", {}, String(v))))));
}

$("profile").addEventListener("change", showProfile);
$("only-changed").addEventListener("change", showDiff);
Promise.all([showProfile(), showDiff(), showEvidence()]).catch((error) => {
  document.querySelector("main").prepend(el("p", { className: "error" }, `Could not load demo data (${error.message}).`));
});
