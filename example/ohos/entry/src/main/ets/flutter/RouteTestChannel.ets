import { SJLogUtils as SJLog } from 'sijia_base_kit/src/main/ets/components/plugin/log/SJLogUtils';
import { common, Want, UIAbility } from '@kit.AbilityKit';
import { hilog, hidebug } from '@kit.PerformanceAnalysisKit';
import fs from '@ohos.file.fs';
import util from '@ohos.util';
import { FlutterEngine, MethodResult } from '@ohos/flutter_ohos';
import SJInvokePlugin from 'sijia_invoke';
import { SJMethodChannel } from 'sijia_invoke/src/main/ets/components/plugin/method_channel/SJMethodChannel';
import SJFlutterAbility from 'sijia_page_router/src/main/ets/components/plugin/page/SJFlutterAbility';
import SJFlutterEntry from 'sijia_page_router/src/main/ets/components/plugin/page/SJFlutterEntry';
import { EngineLifecycleListener } from '@ohos/flutter_ohos/src/main/ets/embedding/engine/FlutterEngine';
import { SJMapParser } from 'sijia_base_kit/src/main/ets/components/utils/SJUniqueKey';
import { SJPageManager, SJBasePage } from 'sijia_page_router/src/main/ets/components/plugin/SJPageManager';
import { SJFlutterEngineManager } from 'sijia_page_router';
import { SJSharedEngineBinding } from 'sijia_page_router/src/main/ets/components/plugin/SJSharedEngineBinding';

const TAG: string = 'PageRouter';
const TAG1: string = 'SJRouteHost';
const CHANNEL = 'sijia_page_router_example/host';

class PageRecord {
    page: WeakRef<SJBasePage>;
    hostAbility: WeakRef<UIAbility> | null = null;
    id: string;
    kind: string;
    destroyed: boolean = false;
    created: boolean = false;
    foreground: boolean = false;
    shown: boolean = false;
    visible: boolean = false;
    constructor(page: SJBasePage, kind: string) {
        this.page = new WeakRef(page);
        this.id = page.getPageId();
        this.kind = kind;
        this.shown = kind !== 'entry';
        const host = page.getHostAbility();
        if (host) this.hostAbility = new WeakRef(host);
    }
}
class EngineRecord {
    engine: WeakRef<FlutterEngine>;
    pageId: string;
    instanceId: string;
    nativePointer: string;
    request: Record<string, Object>;
    destroyCount: number = 0;
    constructor(engine: FlutterEngine, page: SJBasePage, occurrence: number) {
        this.engine = new WeakRef(engine);
        this.pageId = page.getPageId();
        // 仅为测试历史编号；存活与释放依据实际 WeakRef / nativeShellHolderId。
        this.instanceId = occurrence.toString();
        this.nativePointer = String(engine.getFlutterNapi().nativeShellHolderId);
        const observation1: Record<string, Object> = SJMapParser.toRecord(new Map<Object, Object>([]));
        this.request = page.getPageRouteRequest()?.toRecord() ?? (observation1);
    }
}
class EngineObserver implements EngineLifecycleListener {
    private record: EngineRecord;
    private host: RouteTestChannel;
    constructor(record: EngineRecord, host: RouteTestChannel) {
        this.record = record;
        this.host = host;
    }
    onPreEngineRestart(): void {
        const observation2: Record<string, Object> = SJMapParser.toRecord(new Map<Object, Object>([["pageId", this.record.pageId], ["instanceId", this.record.instanceId]]));
        this.host.nativeEvent('ohos.engine.restart', (observation2));
    }
    onEngineWillDestroy(): void {
        this.record.destroyCount++;
        const observation3: Record<string, Object> = SJMapParser.toRecord(new Map<Object, Object>([["pageId", this.record.pageId], ["instanceId", this.record.instanceId], ["count", this.record.destroyCount], ["nativePointer", this.record.nativePointer]]));
        this.host.nativeEvent('ohos.engine.destroy', (observation3));
    }
}
/** 示例测试观测。历史只保存值与弱引用，不替插件清索引或强行销毁引擎。 */
export class RouteTestChannel extends SJMethodChannel {
    private static instance: RouteTestChannel | null = null;
    static shared(context?: common.Context): RouteTestChannel {
        if (RouteTestChannel.instance === null) {
            if (!context)
                throw new Error('RouteTestChannel requires its first application context');
            RouteTestChannel.instance = new RouteTestChannel(context.getApplicationContext());
        }
        return RouteTestChannel.instance;
    }
    private pages: Array<PageRecord> = [];
    private engines: Array<EngineRecord> = [];
    private nativeEvents: Array<Record<string, Object>> = [];
    private dartEvents: Array<Record<string, Object>> = [];
    private failures: Array<Record<string, Object>> = [];
    private reportCount: number = 0;
    private autoRun: boolean = false;
    private autoRunIssued: boolean = false;
    private autoRunCase: string = '';
    private stressCycles: number = 30;
    private startDelayMillis: number = 2500;
    private eventSequence: number = 0;
    private gcSequence: number = 0;
    private backSequence: number = 0;
    private heapSequence: number = 0;
    private session: string = util.generateRandomUUID();
    private directory: string;
    private filesDirectory: string;
    private constructor(context: common.Context) {
        super(CHANNEL);
        this.filesDirectory = context.filesDir;
        this.directory = `${context.filesDir}/route-tests/${this.session}`;
        fs.mkdirSync(this.directory, true);
        SJLog.i(String(`SESSION ${this.session} directory=${this.directory}`), null, TAG, TAG1);
    }
    configureLaunch(want: Want): void {
        const enabled = want.parameters?.['sjRouterAutoRun'];
        this.autoRun = enabled === true || enabled === 'true';
        const testCase = want.parameters?.['sjRouterAutoRunCase'];
        this.autoRunCase = typeof testCase === 'string' ? testCase : '';
        const cycles = Number(want.parameters?.['sjRouterStressCycles'] ?? 30);
        this.stressCycles = Number.isFinite(cycles) ? Math.max(1, Math.min(100, cycles)) : 30;
    }
    track(page: SJBasePage, kind: string): PageRecord {
        for (const item of this.pages)
            if (item.page.deref() === page)
                return item;
        const item = new PageRecord(page, kind);
        if (kind === 'entry') {
            const host = item.hostAbility?.deref();
            for (const parent of this.pages) {
                if (host && parent.kind !== 'entry' && parent.hostAbility?.deref() === host) {
                    item.foreground = parent.foreground && !parent.destroyed;
                    break;
                }
            }
        }
        this.pages.push(item);
        return item;
    }
    private trackEngine(page: SJBasePage, engine: FlutterEngine): EngineRecord {
        this.track(page, page instanceof SJFlutterEntry ? 'entry' : 'flutter');
        for (const item of this.engines) {
            if (item.engine.deref() === engine) {
                return item;
            }
        }
        const record = new EngineRecord(engine, page, this.engines.length + 1);
        for (const existing of this.engines) {
            if (existing.destroyCount === 0 && existing.nativePointer === record.nativePointer) {
                throw new Error('Different pages share one active native engine');
            }
        }
        this.engines.push(record);
        engine.addEngineLifecycleListener(new EngineObserver(record, this));
        const observation5: Record<string, Object> = SJMapParser.toRecord(new Map<Object, Object>([["pageId", record.pageId], ["instanceId", record.instanceId], ["nativePointer", record.nativePointer], ["request", record.request]]));
        this.nativeEvent('ohos.engine.create', observation5);
        return record;
    }
    runAgain(page: SJFlutterAbility): void {
        const engine = page.getFlutterEngine();
        if (engine) {
            SJInvokePlugin.invokeFlutterEngine(engine, CHANNEL, 'runTests',
                new Map<Object, Object>([['stressCycles', this.stressCycles]]));
        }
    }
    lifecycle(page: SJBasePage, kind: string, name: string): void {
        const record = this.track(page, kind);
        if (name === 'create' && !record.created && !record.destroyed) {
            if (page instanceof SJFlutterAbility || page instanceof SJFlutterEntry) {
                const engine = page.getFlutterEngine();
                if (engine) this.trackEngine(page, engine);
            }
            record.created = true;
            const observation6: Record<string, Object> = SJMapParser.toRecord(new Map<Object, Object>([["pageId", record.id], ["kind", kind]]));
            this.nativeEvent(`ohos.${kind}.create`, (observation6));
            this.updateVisibility(record);
        }
        else if (name === 'destroy' && !record.destroyed) {
            record.foreground = false;
            this.updateVisibility(record);
            record.destroyed = true;
            const observation7: Record<string, Object> = SJMapParser.toRecord(new Map<Object, Object>([["pageId", record.id], ["kind", kind]]));
            this.nativeEvent(`ohos.${kind}.destroy`, (observation7));
        }
    }
    abilityVisibility(page: SJBasePage, kind: string, foreground: boolean): void {
        const record = this.track(page, kind);
        record.foreground = foreground;
        const observation8: Record<string, Object> = SJMapParser.toRecord(new Map<Object, Object>([["pageId", record.id], ["foreground", foreground]]));
        this.nativeEvent('ohos.callback.ability', (observation8));
        this.updateVisibility(record);
        const host = record.hostAbility?.deref();
        for (const child of this.pages) {
            if (host && child.kind === 'entry' && !child.destroyed && child.hostAbility?.deref() === host) {
                child.foreground = foreground;
                this.updateVisibility(child);
            }
        }
    }
    pageVisibility(page: SJBasePage, kind: string, shown: boolean): void {
        const record = this.track(page, kind);
        record.shown = shown;
        const observation9: Record<string, Object> = SJMapParser.toRecord(new Map<Object, Object>([["pageId", record.id], ["shown", shown]]));
        this.nativeEvent('ohos.callback.page', (observation9));
        this.updateVisibility(record);
    }
    private updateVisibility(record: PageRecord): void {
        const visible = record.created && record.foreground && record.shown && !record.destroyed;
        if (visible !== record.visible) {
            record.visible = visible;
            const observation10: Record<string, Object> = SJMapParser.toRecord(new Map<Object, Object>([["pageId", record.id], ["kind", record.kind]]));
            this.nativeEvent(`ohos.${record.kind}.${visible ? 'appear' : 'disappear'}`, (observation10));
        }
    }
    nativeEvent(name: string, fields: Record<string, Object>): void {
        const observation11: Record<string, Object> = SJMapParser.toRecord(new Map<Object, Object>([["event", name], ["time", Date.now()], ["sequence", ++this.eventSequence]]));
        const value: Record<string, Object> = (observation11);
        Object.keys(fields).forEach((key: string) => { value[key] = fields[key]; });
        this.nativeEvents.push(value);
        this.append(value);
        SJLog.i(String(JSON.stringify(value)), null, TAG, TAG1);
    }
    private append(value: Record<string, Object>): void {
        this.write(`${this.directory}/events.jsonl`, JSON.stringify(value) + '\n', true);
    }
    private write(path: string, value: string, append: boolean = false): void {
        const mode = fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY | (append ? fs.OpenMode.APPEND : fs.OpenMode.TRUNC);
        const file = fs.openSync(path, mode);
        try {
            fs.writeSync(file.fd, value);
        }
        finally {
            fs.closeSync(file);
        }
    }
    snapshot(): Record<string, Object> {
        const pages: Array<Record<string, Object>> = [];
        for (const page of SJPageManager.getAllPages()) {
            const observed = this.pages.find((item: PageRecord) => item.page.deref() === page);
            const routes = page instanceof SJFlutterAbility || page instanceof SJFlutterEntry
                ? page.getFlutterNavigator()?.getFlutterRouteList() ?? [] : [];
            const observation13: Record<string, Object> = SJMapParser.toRecord(new Map<Object, Object>([]));
            const observation14: Record<string, Object> = SJMapParser.toRecord(new Map<Object, Object>([["pageId", page.getPageId()], ["url", page.getPageRouteRequest()?.getUrl() ?? ''], ["kind", observed?.kind === 'native' ? 'native' : 'flutter'], ["routes", routes], ["request", page.getPageRouteRequest()?.toRecord() ?? (observation13)]]));
            pages.push((observation14));
        }
        const records: Array<Record<string, Object>> = [];
        const active: Array<string> = [];
        const alive: Array<string> = [];
        let destroyed = 0;
        for (const item of this.engines) {
            const engine = item.engine.deref();
            const attached = engine ? engine.getFlutterNapi().isAttached() : false;
            if (engine && SJFlutterEngineManager.isSharedEngine(engine)) {
                for (const page of this.pages) {
                    if (SJPageManager.engine(page.id) === engine) {
                        alive.push(page.id);
                        if (attached) active.push(page.id);
                    }
                }
            } else if (engine) {
                alive.push(item.pageId);
                if (attached && item.destroyCount === 0) active.push(item.pageId);
            }
            if (item.destroyCount > 0)
                destroyed++;
            const observation15: Record<string, Object> = SJMapParser.toRecord(new Map<Object, Object>([["pageId", item.pageId], ["engineId", item.instanceId], ["instanceId", item.instanceId], ["alive", engine !== undefined], ["attached", attached], ["destroyCount", item.destroyCount], ["request", item.request]]));
            records.push((observation15));
        }
        const controllers: Array<string> = [];
        for (const item of this.pages)
            if (item.page.deref())
                controllers.push(item.id);
        const observation16: Record<string, Object> = SJMapParser.toRecord(new Map<Object, Object>([["platform", 'ohos'], ["sessionId", this.session], ["pages", pages], ["topId", SJPageManager.getTopPage()?.getPageId() ?? ''], ["isTransitioning", false], ["engineIds", active], ["engineAliveIds", alive], ["controllerAliveIds", controllers], ["managerPageIds", pages.map((page: Record<string, Object>) => page['pageId'])], ["engineCreated", this.engines.length], ["engineDestroyed", destroyed], ["engineActive", active.length], ["engineRecords", records], ["nativeEvents", this.nativeEvents.slice()], ["dartEvents", this.dartEvents.slice()], ["sessionFailures", this.failures.slice()]]));
        const instances = new Set<string>();
        const sharedIds: string[] = [];
        for (const item of this.engines) {
            const engine = item.engine.deref();
            if (engine && engine.getFlutterNapi().isAttached()) instances.add(item.nativePointer);
        }
        for (const page of this.pages) {
            if (SJFlutterEngineManager.isSharedEngine(SJPageManager.engine(page.id))) sharedIds.push(page.id);
        }
        const owner = SJSharedEngineBinding.owner();
        observation16['engineInstanceCount'] = instances.size;
        observation16['sharedEnginePageIds'] = sharedIds;
        observation16['sharedEngineOwnerId'] = owner instanceof SJFlutterAbility || owner instanceof SJFlutterEntry
            ? owner.getPageId() : '';
        observation16['sharedEngineDisplayingUI'] = owner?.getFlutterView()?.isAttachedToFlutterEngine() === true &&
            owner?.getFlutterEngine()?.getFlutterNapi().isDisplayingFlutterUi === true;
        observation16['managerEnginePageIds'] = this.pages.filter(item => SJPageManager.engine(item.id) !== null).map(item => item.id);
        return (observation16);
    }
    private reply(result: MethodResult, value: Record<string, Object>): void { result.success(SJMapParser.toMap(value)); }
    onMethodCall(method: string, argumentsMap: Map<Object, Object>, result: MethodResult): void {
        try {
            const pageId = SJMapParser.getString(argumentsMap, 'pageId') ?? '';
            if (method === 'bootstrap') {
                const page = SJPageManager.getPage(pageId);
                const engine = page instanceof SJFlutterAbility || page instanceof SJFlutterEntry
                    ? page.getFlutterEngine() : null;
                if (!page || !page.getPageRouteRequest() || !engine) {
                    result.error('page_not_registered', 'No Flutter page is registered for this engine.', pageId);
                    return;
                }
                const record = this.trackEngine(page, engine);
                const run = page.getPageRouteRequest()?.getUrlHeadPart() === 'sijia://flutter/main' &&
                    this.autoRun && !this.autoRunIssued;
                if (run)
                    this.autoRunIssued = true;
                const observation17: Record<string, Object> = SJMapParser.toRecord(new Map<Object, Object>([["pageId", record.pageId], ["instanceId", record.instanceId], ["pageRouteRequest", record.request], ["nativeRouting", true], ["autoRun", run], ["platform", 'ohos'], ["stressCycles", this.stressCycles], ["startDelayMillis", this.startDelayMillis], ["sessionId", this.session], ["reportDirectory", this.directory]]));
                observation17['autoRunCase'] = this.autoRunCase;
                this.reply(result, observation17);
                return;
            }
            const instanceId = SJMapParser.getString(argumentsMap, 'instanceId');
            const record = this.engines.find(item => item.pageId === pageId && item.instanceId === instanceId);
            if (!record) {
                result.error('page_not_registered', 'No engine is registered for this page instance.', pageId);
                return;
            }
            const args = SJMapParser.getMap(argumentsMap, 'payload');
            if (method === 'snapshot') {
                this.reply(result, this.snapshot());
            }
            else if (method === 'recordEvent') {
                const value = SJMapParser.toRecord(args);
                this.append(value);
                const name = String(value['event']);
                if (name.startsWith('lifecycle.') || name === 'page.firstFrame')
                    this.dartEvents.push(value);
                if (name === 'check' && value['passed'] === false)
                    this.failures.push(value);
                result.success(null);
            }
            else if (method === 'finish') {
                const path = `${this.directory}/report-${++this.reportCount}.json`;
                const report = SJMapParser.toRecord(args);
                this.write(path, JSON.stringify(report));
                // Newer device images restrict shell access to application data.
                // Emit a compact result as well as keeping the complete report.
                const summary: Record<string, Object> = {};
                for (const key of ['platform', 'passed', 'failed', 'skipped', 'cases']) {
                    const value = report[key];
                    if (value !== undefined) summary[key] = value;
                }
                summary['nativeReportPath'] = path;
                summary['reportKind'] = 'summary';
                SJLog.i(`REPORT_RESULT ${JSON.stringify(summary)}`, null, TAG, TAG1);
                SJLog.i(String(`REPORT path=${path}`), null, TAG, TAG1);
                const observation18: Record<string, Object> = SJMapParser.toRecord(new Map<Object, Object>([["reportPath", path]]));
                this.reply(result, (observation18));
            }
            else if (method === 'diagnostic') {
                const action = SJMapParser.getString(args, 'action') ?? '';
                if (action === 'collect') {
                    // 外部测试驱动收到请求后调用 hidumper --mem-jsheap <pid> --gc。
                    // 延时仅给采集窗口；成功仍由实际 WeakRef 存活集合判定。
                    SJLog.i(String(`GC_REQUEST ${++this.gcSequence}`), null, TAG, TAG1);
                    setTimeout(() => { this.reply(result, this.snapshot()); }, 700);
                }
                else if (action === 'back') {
                    SJLog.i(`BACK_REQUEST ${++this.backSequence}`, null, TAG, TAG1);
                    setTimeout(() => { this.reply(result, this.snapshot()); }, 700);
                }
                else if (action === 'checkpoint') {
                    const state = this.snapshot();
                    const observation19: Record<string, Object> = SJMapParser.toRecord(new Map<Object, Object>([["snapshot", state], ["pssKb", Number(hidebug.getPss())], ["nativeAllocatedBytes", Number(hidebug.getNativeHeapAllocatedSize())]]));
                    this.reply(result, (observation19));
                }
                else if (action === 'heapSnapshot') {
                    // API 9 writes <name>.heapsnapshot directly to application filesDir.
                    const name = `sj-router-heap-${++this.heapSequence}`;
                    hidebug.dumpJsHeapData(name);
                    const path = `${this.filesDirectory}/${name}.heapsnapshot`;
                    const size = fs.statSync(path).size;
                    this.reply(result, SJMapParser.toRecord(new Map<Object, Object>([
                        ['path', path], ['fileName', `${name}.heapsnapshot`],
                        ['sizeBytes', size], ['sessionId', this.session]
                    ])));
                }
                else
                    result.error('ohos_test_unknown_diagnostic', action, null);
            }
            else
                result.notImplemented();
        }
        catch (error) {
            SJLog.e(String(`Host error ${method}: ${String(error)}`), null, TAG, TAG1);
            result.error('ohos_test_host_error', String(error), null);
        }
    }
}
