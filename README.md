![banner](https://github.com/kichkiro/kichkiro/blob/main/assets/banners/banner_infra-nsx-deploy.png?raw=true)

# infra-nsx-deploy

Terraform project for deploying a VMware NSX environment in ordered, independent
stages.     
Each directory under `project/` is a Terraform root and is applied only after
the previous stage has completed successfully.  

## Topology

Example topology deployed by this project, using the default values from 
[`project/.env.example`](project/.env.example).

![NSX deployment topology](https://github.com/kichkiro/kichkiro/blob/main/assets/locals/infra-nsx-deploy/infra-nsx-deploy_topology.png?raw=true)

## Requirements

Tested baseline:

- Control node: Ubuntu 26.04 LTS
- Terraform: 1.15.5
- VMware ESXi: 8.0U2b
- VMware vCenter: 8.0.2
- VMware NSX: 4.1.2.3

Before running fabric and networking stages, verify:

- vCenter and ESXi versions are supported by the target NSX release.    
- vLCM uses "Manage all hosts in the cluster with a single image".  
  NSX does not support vLCM clusters managed with cluster-level desired
  configuration.    
- The vDS used by host and edge transport nodes has at least two physical
  uplinks.  
- MTU `9000` is available end-to-end on the NSX datapath: vDS, ESXi vmkernel TEP
  path, edge datapath, and physical network devices.    
- ESXi hosts targeted by the host transport node profile are not in maintenance
  mode. 
- DNS and NTP are consistent across Terraform host, vCenter, ESXi and NSX
  Manager.  
- A valid NSX license is assigned before applying `project/2-fabric`.   

> [!WARNING]
> NSX Edge deployment can fail with an OVF certificate validation error on
> affected NSX 3.x and 4.x releases: `VALIDATION_ERROR: CERTIFICATE_EXPIRED`.   
> Broadcom documents the workaround here:
> <https://knowledge.broadcom.com/external/article/424034>

## Quickstart

Create an environment file and load it before running each stage:

```sh
cp project/.env.example project/.env
# edit project/.env with your values

cd project
set -a && source .env && set +a
```

Run stages in order:

```sh
cd project/0-bootstrap
terraform init
terraform plan
terraform apply

# repeat init/plan/apply for each following stage
```

Stage order:

```sh
0-bootstrap -> 1-appliances -> 2-fabric -> 3-networking
```

## Stages

### `0-bootstrap`

Deploys the NSX Manager appliances on vSphere.  
This stage creates the VMs only; cluster formation is handled later through the
NSX API.

#### `00_deploy_managers.tf`

Creates NSX Unified Appliance VMs from a local OVA, maps the management network,
injects OVA properties, and waits until the NSX API is reachable.
At this point the appliances are still independent nodes.   
They have management IP addresses, DNS, NTP and credentials, but they do not yet
form a cluster and there is no VIP. 

<details>
<summary>NSX Manager appliances explained</summary>

NSX Manager is the control plane for NSX.   
It stores configuration, exposes the Policy and Manager APIs, and coordinates
realization of NSX objects across hosts and edge nodes.     
</details>

### `1-appliances`

Forms the NSX Manager cluster and assigns the management VIP used by later
stages.

#### `00_cluster_manager.tf`

Joins the deployed NSX Manager nodes into a single manager cluster and waits for
cluster stability.

<details>
<summary>NSX Manager cluster explained</summary>

The manager cluster provides availability for the NSX control plane.    
The three manager nodes share cluster state and coordinate API, UI and policy
operations.

The cluster is not in the data path for normal VM traffic, but it is required
for configuration, realization, monitoring and lifecycle operations.       
Losing the cluster does not immediately stop already realized forwarding, but it
prevents safe configuration changes and can affect operations that depend on the
control plane.
</details>

#### `01_virtual_ip.tf`

Configures the NSX Manager cluster virtual IP.

<details>
<summary>NSX Manager VIP explained</summary>

The VIP is the stable management endpoint for the NSX cluster.  
Operators and automation should use the VIP instead of individual manager node
addresses.  
If one manager is unavailable, the VIP can move to another node and keep the
management endpoint consistent.
</details>

### `2-fabric`

Builds the NSX fabric: vCenter registration, transport zones, TEP pools, host
transport node profile, edge transport nodes and edge cluster.

#### `00_compute_manager.tf`

Registers vCenter as an NSX Compute Manager and waits for realization.

<details>
<summary>Compute Manager explained</summary>

The Compute Manager is the vCenter integration object in NSX.   
It allows NSX to discover clusters, hosts, VDS objects, datastores and networks,
and to deploy or configure NSX components through vCenter.
For host preparation, NSX needs the Compute Manager to map vSphere inventory
objects to NSX transport node constructs.   
For Edge deployment, it also gives NSX the placement information needed to
deploy Edge VMs on the target vSphere cluster.
</details>

#### `01_uplink_profiles.tf`

Creates separate uplink profiles for host transport nodes and edge transport
nodes.  
The edge profile uses MTU `9000`, an edge TEP VLAN and named teaming policies
for north-south uplink selection.
The host profile does not set MTU explicitly because host transport nodes use
the MTU configured on the backing vDS.
Therefore, verify that the vDS MTU is actually `9000` and that the same MTU is
available on the whole TEP path.

<details>
<summary>Uplink Profiles explained</summary>

An uplink profile describes how NSX maps logical uplinks to physical NICs and
which teaming policy is used for traffic leaving a transport node.  
For hosts, the profile is used mainly for overlay traffic carried by host TEPs. 
For edges, the profile carries both edge TEP traffic and VLAN-backed uplink
traffic used by Tier-0 external interfaces. 
Named teaming policies are important because a VLAN segment can select a
specific policy, for example one uplink segment using the first physical path
and another using the second.   
In this project the edge profile keeps MTU `9000` hardcoded because jumbo MTU is
required consistently on the NSX datapath and should not drift by environment
variable.
</details>

#### `02_transport_zones.tf`

Creates the overlay transport zone and the VLAN-backed transport zone.

<details>
<summary>Transport Zones explained</summary>

A transport zone defines the scope where NSX segments can exist and which
transport nodes can attach to them.     

The overlay transport zone is used for GENEVE-backed segments.  
It allows workloads on different ESXi hosts to communicate over host TEP tunnels
without requiring every workload network to exist as a physical VLAN.

The VLAN transport zone is used for VLAN-backed segments.
In this design it is used by Edge nodes for Tier-0 uplink segments, which
connect NSX routing to the physical network without overlay encapsulation.
</details>

#### `03_ip_pool.tf`

Creates static IP pools for host TEPs and edge TEPs.

<details>
<summary>TEP IP pools explained</summary>

TEP means Tunnel Endpoint.  
A TEP is the IP endpoint used by NSX transport nodes to send and receive
encapsulated overlay traffic.   

Host TEPs live on ESXi hosts and carry overlay traffic between hypervisors. 
Edge TEPs live on NSX Edge nodes and allow edge services to participate in the
overlay when needed.    
Keeping host and edge TEP pools separate makes routing, troubleshooting and
capacity planning clearer.
</details>

#### `04_host_transport_node_profile.tf`

Creates the host transport node profile for the target vSphere cluster. 
It attaches the overlay transport zone, host TEP pool and host uplink profile to
the selected VDS.

<details>
<summary>Host Transport Node Profile explained</summary>

A host transport node profile is a reusable NSX configuration applied to a
vSphere cluster.    
It tells NSX how each ESXi host should be prepared: which VDS to use, which
transport zones to join, which uplink profile to apply and where TEP IPs come
from.

Applying a profile at cluster level keeps hosts consistent. 
New hosts added to the cluster can receive the same NSX networking layout
without duplicating manual configuration.
</details>

#### `05_host_transport_node_collection.tf`

Applies the host transport node profile to the selected vSphere compute cluster
and waits for realization.

<details>
<summary>Host Transport Node Collection explained</summary>

The host transport node collection is the NSX object that binds a host transport
node profile to a vCenter compute collection, usually a cluster.

After this object is realized, the ESXi hosts become NSX host transport nodes.  
They can then host overlay-backed segments and participate in NSX distributed
networking.
</details>

#### `06_edge_uplinks.tf`

Creates two ephemeral trunk portgroups on the vDS for Edge datapath interfaces.     
Both portgroups allow VLAN `0-4094`; teaming pins each portgroup to a different
active VDS uplink with the other as standby.

<details>
<summary>Edge datapath portgroups explained</summary>

NSX Edge VMs need datapath interfaces in addition to management.        
These interfaces connect to vSphere portgroups that carry TEP and VLAN uplink
traffic.

The portgroups are configured as trunks because NSX decides which VLANs are used
by edge TEPs and Tier-0 uplink segments.    
The explicit failover order gives two deterministic physical paths: one
portgroup prefers the first VDS uplink, the other prefers the second.
</details>

#### `07_edge_nodes.tf`

Deploys NSX Edge transport nodes, attaches management and datapath networks,
joins overlay and VLAN transport zones, maps `fp-eth0` and `fp-eth1` to NSX
uplinks, and waits for realization.

<details>
<summary>Edge Transport Nodes explained</summary>

An Edge transport node is an NSX Edge appliance prepared for NSX forwarding and
services.   
It is a transport node like an ESXi host, but its role is different: it runs
centralized services such as Tier-0/Tier-1 routing, BGP, NAT, VPN, gateway
firewall and bridging.      

In this project each edge has management connectivity plus two datapath
interfaces.     
The datapath interfaces are mapped to NSX uplinks so that later Tier-0 uplink
segments can choose the intended physical path through named teaming policies.
</details>

#### `08_edge_cluster.tf`

Creates an Edge Cluster from the realized Edge transport nodes.

<details>
<summary>Edge Cluster explained</summary>

An Edge Cluster groups Edge transport nodes into a capacity and availability
domain for centralized NSX services.

Tier-0 and Tier-1 gateways do not run directly on an arbitrary edge.    
Their locale services are placed on an Edge Cluster, and NSX selects member
edges for active, standby or active-active behavior depending on the gateway
configuration.
</details>

### `3-networking`

Builds the routing layer on top of the fabric: Tier-0 uplink segments, Tier-0
gateway, external interfaces, route redistribution, BGP and Tier-1 gateway.

#### `00_t0_uplink_segments.tf`

Creates VLAN-backed segments used as external uplink networks for the Tier-0.
The VLAN transport zone is looked up by display name only, which keeps this
stage compatible with NSX Local Manager endpoints. Do not set Global Manager
provider mode for this project unless the provider endpoint is actually an NSX
Global Manager.

<details>
<summary>Tier-0 uplink segments explained</summary>

Tier-0 uplink segments are not workload networks.   
They are transit VLANs between NSX Edge datapath interfaces and the physical
routing infrastructure.

Each uplink segment belongs to the VLAN transport zone and uses one named
teaming policy from the edge uplink profile.    
That binding determines which edge datapath uplink is preferred for that
external VLAN.
</details>

#### `01_t0_gateway.tf`

Creates the Tier-0 gateway with active-active high availability, locale service
placement on the Edge Cluster (using the default locale service) and transit
subnets.

<details>
<summary>Tier-0 Gateway explained</summary>

The Tier-0 Gateway is the north-south routing boundary of NSX.      
It connects NSX logical networking to the physical network.

In active-active mode, multiple Edge nodes can forward north-south traffic at
the same time.      
The locale service binds the Tier-0 to an Edge Cluster (we use the default
locale service, which NSX creates automatically) and is where edge-specific
routing services, such as BGP and external interfaces, are realized.       

Route redistribution controls which NSX routes are eligible to be advertised to
external routing protocols.     
For example, connected Tier-1 routes or NAT routes can be redistributed into
BGP.
</details>

#### `02_t0_external_interfaces.tf`

Creates external Tier-0 interfaces on the uplink segments, distributed across
exactly two Edge Cluster members (fixed dual-edge design), with MTU `9000`.

<details>
<summary>Tier-0 external interfaces explained</summary>

An external interface is the IP interface of the Tier-0 on a VLAN-backed uplink
segment.        
It is the point where the logical Tier-0 router meets the physical network.

In the fixed dual-edge design, each uplink VLAN has one interface on each of the
two Edge members.     
Those interface IPs are later used as BGP source addresses toward the physical
routers.
</details>

#### `03_t0_bgp.tf`

Configures BGP on the Tier-0 and creates BGP neighbors.
The provider uses the default Local Manager site context; this file does not set
`site_path`.

<details>
<summary>BGP on Tier-0 explained</summary>

BGP is the routing protocol used between the NSX Tier-0 and the physical
network.    
It lets NSX advertise routes learned from Tier-1 gateways and learn external
routes from physical routers.

ECMP allows NSX to use multiple equal-cost paths at the same time.  
With multiple uplinks and multiple Edge members, this gives better path
utilization and failure tolerance than a single active path.

Each BGP neighbor can use multiple Tier-0 external interface IPs as source
addresses, one per Edge member on the same uplink VLAN. In the example
environment, the physical router peers with both Edge members over VLAN 150 and
VLAN 151.

Route filters on BGP neighbors are optional. Leave `route_filtering` empty unless
you intentionally want NSX to filter received or advertised prefixes. If the
physical router is expected to send a default route to NSX, verify that the
router uses `default-originate` and that NSX accepts the prefix.
</details>

#### `04_t1_gateway.tf`

Creates the Tier-1 gateway, attaches it to the Tier-0 and configures route
advertisement toward the Tier-0.

<details>
<summary>Tier-1 Gateway explained</summary>

The Tier-1 Gateway is the routing layer normally used by application or tenant
segments.   
It sits below the Tier-0 and advertises selected routes upward.

Tier-1 gateways are often active-standby when they run centralized services.
The active edge handles the service, while another edge can take over on
failure.    
This is different from an active-active Tier-0, which is optimized for
north-south routing scale and ECMP.
</details>

## Operational Notes

- Terraform state is local to each stage directory unless you configure a
  backend.
- Run stages in order.  
  Later stages use objects created by earlier stages.
- `project/.env` contains environment-specific values and should not be
  committed.
- MTU `9000` is intentionally hardcoded where NSX datapath objects require it.
- `project/3-networking` creates routing only; it does not create workload
  segments or VMs. To test end-to-end north-south traffic, create an overlay
  segment attached to the Tier-1 gateway and place a VM on it.
- After applying `project/3-networking`, validate BGP from the physical router
  and from the Tier-0 service router VRF on each Edge. The physical router should
  show all Edge peerings established, and NSX should learn a default route or
  specific external routes if workloads need outbound connectivity.

## References

- [vSphere provider](https://registry.terraform.io/providers/vmware/vsphere/latest/docs)
- [NSX provider](https://registry.terraform.io/providers/vmware/nsxt/latest/docs)
- [vLCM Config Manager is enabled on this cluster. Applying Transport Node Profile is not allowed.](https://knowledge.broadcom.com/external/article/373968/vlcm-config-manager-is-enabled-on-this-c.html)
- ["OVF certificate validation failed. Error: [VALIDATION_ERROR: CERTIFICATE_EXPIRED; ]" error for NSX Edge Install/Redeploy/Resize](https://knowledge.broadcom.com/external/article/424034)

## License

See [LICENSE](./LICENSE)
