--[[

							Table Utils
						 Read Before Using
	
	Version: 1.3.0
	
	Release Version: 1.3.0

	TODO: 
	TableUtils.new() --> This is the normal Table. Examples:
	`local Table=TableUtils.new()`.
	
	Table:push(Element) --> Adds a element for the new table you created:
	`Table:push('This is a value!')
	 Table:push(123)
	 Table:push(function() print 'Hello World!' end))
	`
	
	Table:pop() --> Removes and returns the first element on the table:
	`Table:push('Forward')-- element adding
	 Table:push('Backward')
	 
	 --The first item on the entry is the first to be removed
	 local NEXT=Table:pop()
	 print(NEXT) --Output: 'Forward'
	 -- Now it will print the next element on the list:
	 
	 print(Table:pop()) --Output: 'Backward'
	`
	
	Table:removeAt(IndexNumber) --> Removes a element by its index on the table. Examples: [1]='Cheese Burger'
	`Table:push('Cheese') --the first entry
	 Table:removeAt(1) --Removed: 'Cheese'
	`
	
	Table:remove(Element) --> Removes a element by its name:
	`Table:push('Hello World!')
	 Table:remove('Hello World!') --Removed: 'Hello World!'
	`
	
	Table:isEmpty() --> Verifies if the table is empty:
	`if Table:isEmpty() then
	 	print('The Table is Empty!!')
	 end
	`
	
	Table:size() --Returns the amount of existing elements in the table:
	`Table:push('Bread')
	 Table:push('Cheese')
	 Table:push('Ketchup')
	 Table:push('Meat')
	 
	 print(Table:size())-- Output: 4
	`
	
	Table:onPush()--A function that executes whats inside of it when a element is added:
	`Table:onPush(function(item,size)
	 	print(string.format('New item added: %s / Total: %d', tostring(item), currentSize))
	 end)
	`
	--INFO: This function isn't recommended for casual uses
	Table:_notify() --> A internal function that can be used for warning via :push automatically. . You still can use it by forcing firing a manual event:
	`Table:onPush(function(item,i)
		 print('Alert received for item',item)
	 end)
	 
	 Table:_notify('Banana')--Output: Alert received for item Banana
	`
	
	Table:process()-- Executes a function for every element on the table on a sequence:
	`Table:push('Loading 1')
	 Table:push('Connecting...')
	 Table:push('Loading 3')
	 
	 Table:process(function(item,index)
	 	print(string.format('[Index %d] Executing: %s',index,item))
	    if item == 'Connecting...'' then
	        return true 
	    end
	    return true
	 end)
	`

	Table:find() -- Works like `table.find` but returns the object position:
	`local p=Table:find(object1)
	if p then
		print('object found at position %d',p);
	else
		print('target Object could not be found');
	end
	`
	
	Table:stopProcess() --> Stops a currently running :process function for a table. Examples:
	`Table:push('Apple A')
	 Table:push('Apple B')
	 Table:push('Apple C')
	 
	 Table:process(function(item,index)
	 	if item=='Apple C' then
	 	 print('Counting reached its condition, stopping...')
	 	 -- OR --
	 	 Table:stopProcess()
	 	 --return false <-Only if you don't want to use stopProcess
	 	end
	 	return true
	 end)
	`
	
	--INFO: This function isn't recommended for casual uses
	Table:_run() --> A internal functon that can be used for :process method.
	
	Table:clear() --> Destroy every existing element on the table. This function also can return true or false when realizing the action.
	`Table:push('Banana')
	 Table:push('Banana 2')
	 Table:push('Apple ')
	 Table:push('Apple')
	 Table:push('Apple 1')
	 
	 Table:clear() --> everything will be destroyed
	 -- OR --
	 if Table:clear() then
	 	print('Successfully cleared Table!')
	 else
	 	print('Something went wrong!')
	 end
	`
]]
local TableUtils={};
TableUtils.__index = TableUtils
function TableUtils.new()
	local self=setmetatable({}, TableUtils);
	self._list={};            -- guarda nós: {v=valor, removed=false, id=n}
	self._first=1;
	self._last=0;
	self._listeners={};
	self._isProcessing=false;
	self._runId=0;            -- identifica o loop de process ativo
	self._handler=nil;
	self._destroyed=false;
	self._pending={};         -- fila de notificações do onPush esperando a vez
	self._notifying=false;
	self._counter=0;          -- id sequencial de cada item adicionado
	return self;
end;
function TableUtils:push(value)
	if self:isDestroyed() then
		warn('TableUtils:push() ignored: the table is already destroyed (:destroy())');
		return;
	end;
	if value==nil then
		warn('TableUtils:push() ignored: attempted to add a nil value to the table');
		return;
	end;
	self._counter = self._counter + 1;
	local node={v=value, removed=false, id=self._counter};
	self._last = self._last + 1;
	self._list[self._last]=node;
	self:_notify(value, node);
	self:_run();
end;
function TableUtils:pop()
	if self:isEmpty() then
		return nil;
	end
	local value=self._list[self._first];
	self._list[self._first]=nil;
	self._first=self._first+1;
	return value;
end;
function TableUtils:removeAt(position)
	if type(position)~='number' then
		warn('TableUtils:removeAt() waits a number as index, but received:', tostring(position));
		return nil;
	end;
	local internalIndex=self._first+position-1;
	if internalIndex<self._first or internalIndex>self._last then
		return nil;
	end;
	local node=self._list[internalIndex];
	node.removed=true;
	for i=internalIndex,self._last-1 do
		self._list[i]=self._list[i+1];
	end
	self._list[self._last]=nil;
	self._last = self._last-1;
	return node.v;
end
function TableUtils:remove(targetValue)
	if targetValue==nil then
		return nil;
	end;
	for i=self._first,self._last do
		if self._list[i]==targetValue then
			local relativePosition=(i-self._first)+1;
			return self:removeAt(relativePosition);
		end;
	end;
	return nil;
end;
function TableUtils:_dispatch(item, node)
	local snapshot=table.clone(self._listeners);
	for _,listener in ipairs(snapshot) do
		if node and node.removed then
			return;
		end;
		local success,err=pcall(listener,item,self:size());
		if not success then
			warn('Error ocurred on a listener while running onPush:', err);
		end;
	end;
end
function TableUtils:clear()
	self:stopProcess();
	self._list={};
	self._first=1;
	self._last=0;
	return true;
end;

function TableUtils:find(targetValue)
    if targetValue==nil then
        return nil;
    end;
    for i=self._first, self._last do
        if self._list[i]==targetValue then
            return(i-self._first)+1;
        end;
    end;
    return nil;
end;

function TableUtils:isEmpty()
	return self._first>self._last;
end;
function TableUtils:size()
	return (self._last-self._first)+1;
end;
function TableUtils:onPush(callback)
	if type(callback) ~= 'function' then
		warn('TableUtils:onPush() waits a function as argument, received:', tostring(callback));
		return;
	end;
	table.insert(self._listeners,callback);
end;
function TableUtils:_notify(item, node)
	if node==nil then
		self:_dispatch(item, nil);
		return;
	end;
	table.insert(self._pending, node);
	if self._notifying then
		return;
	end;
	self._notifying=true;
	while #self._pending>0 do
		local nextNode=table.remove(self._pending,1);
		if not nextNode.removed and not self:isDestroyed() then
			self:_dispatch(nextNode.v, nextNode);
		end;
	end;
	self._notifying=false;
end;
function TableUtils:peek()
	if self:isEmpty() then return nil end
	return self._list[self._first]
end
function TableUtils:list()
	if self:isEmpty() then return nil end
	return self._list;
end
function TableUtils:_run()
	if self._isProcessing or not self._handler or self:isEmpty() or self:isDestroyed() then
		return
	end
	self._isProcessing=true
	self._runId=self._runId+1
	local myRun=self._runId
	task.spawn(function()
		while self._isProcessing and self._runId==myRun and not self:isEmpty() and not self:isDestroyed() do
			local node=self._list[self._first]
			local success,result=pcall(self._handler,node.v,node.id)

			if self._runId~=myRun then
				return
			end

			if node.removed then
			elseif success and result==true then
				self:pop()
			else
				if not success then
					print('Cannot proccess item:', result)
				end
				task.wait()
			end
		end
		if self._runId==myRun then
			self._isProcessing=false
		end
	end)
end

function TableUtils:stopProcess()
	self._isProcessing=false;
end

function TableUtils:process(handlerFunc)
	if type(handlerFunc) ~= "function" then
		print('TableUtils:process() waits a function as argument, received:', tostring(handlerFunc));
		return;
	end;
	self._handler = handlerFunc
	self:_run()
end

function TableUtils:loopWhileExists(callback, interval)
	if type(callback) ~= "function" then
		print('TableUtils:loopWhileExists() waits a function as argument, received:', tostring(callback));
		return;
	end;
	interval = interval or 0;
	if type(interval) ~= "number" or interval < 0 then
		print('TableUtils:loopWhileExists() received an invalid interval, using 0');
		interval = 0;
	end;
	task.spawn(function()
		while not self:isDestroyed() do
			local success,err=pcall(callback,self);
			if not success then
				warn('Error while runningloopWhileExists:', err);
			end;
			task.wait(interval);
		end;
	end);
end

function TableUtils:isDestroyed()
	return self._destroyed==true;
end

function TableUtils:destroy()
	if self:isDestroyed() then
		return;
	end;
	self:clear();
	self._listeners={};
	self._handler=nil;
	self._destroyed=true;
end

return TableUtils;
